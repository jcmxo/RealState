// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title RentToOwn
 * @dev Contrato inteligente para gestión de alquiler con opción de compra
 * @author Desarrollador Web3
 * 
 * Este contrato implementa un sistema de alquiler con opción de compra donde:
 * 1. El inquilino paga rentas mensuales en tokens ERC-20
 * 2. En el último mes puede pagar una reserva para activar la opción de compra
 * 3. Una vez activada la opción, puede ejecutar la compra dentro del plazo establecido
 */
contract RentToOwn is ReentrancyGuard, Pausable, Ownable {
    using SafeERC20 for IERC20;

    // ============ ENUMS ============
    
    /**
     * @dev Estados del contrato siguiendo el patrón de máquina de estados
     */
    enum State {
        Renting,        // Período de alquiler activo
        OptionEligible, // Elegible para activar opción (último mes)
        OptionActive,   // Opción de compra activada
        Purchased,      // Propiedad comprada
        OptionExpired,  // Opción expirada
        Terminated      // Contrato terminado
    }

    // ============ STRUCTS ============
    
    /**
     * @dev Información del contrato de alquiler
     */
    struct ContractInfo {
        uint256 monthlyRent;           // Renta mensual en tokens
        uint256 rentalMonths;          // Número de meses de alquiler
        uint256 reserveAmount;         // Monto de reserva para opción
        uint256 purchasePrice;         // Precio de compra de la propiedad
        IERC20 rentToken;              // Token ERC-20 para pagos
        uint256 lastMonthDueDate;      // Fecha límite para pagar reserva
        uint256 optionExpireDate;      // Fecha límite para ejecutar compra
        bool reserveRefundable;        // Si la reserva es reembolsable
        address tenant;                // Dirección del inquilino
    }

    // ============ STATE VARIABLES ============
    
    ContractInfo public contractInfo;
    State public currentState;
    
    // Tracking de pagos
    mapping(uint256 => bool) public rentPaid; // mes => pagado
    bool public reservePaid;
    bool public lastMonthRentPaid;
    
    // Balances acumulados
    uint256 public totalRentCollected;
    uint256 public reserveCollected;
    
    // ============ EVENTS ============
    
    event RentPaid(uint256 indexed month, address indexed payer, uint256 amount);
    event ReserveLocked(address indexed payer, uint256 amount);
    event OptionActivated(uint256 timestamp);
    event OptionExpired(uint256 timestamp);
    event PurchaseExecuted(address indexed buyer, uint256 amount);
    event RefundProcessed(address indexed to, uint256 amount);
    event Terminated(string reason);
    event StateChanged(State oldState, State newState);

    // ============ MODIFIERS ============
    
    /**
     * @dev Solo el inquilino puede ejecutar esta función
     */
    modifier onlyTenant() {
        require(msg.sender == contractInfo.tenant, "Solo el inquilino puede ejecutar esta accion");
        _;
    }
    
    /**
     * @dev Verifica que el contrato esté en el estado correcto
     */
    modifier inState(State _state) {
        require(currentState == _state, "Estado del contrato incorrecto");
        _;
    }
    
    /**
     * @dev Verifica que no haya expirado la fecha límite
     */
    modifier beforeDeadline(uint256 deadline) {
        require(block.timestamp <= deadline, "Fecha limite excedida");
        _;
    }
    
    /**
     * @dev Verifica que haya expirado la fecha límite
     */
    modifier afterDeadline(uint256 deadline) {
        require(block.timestamp > deadline, "Aun no ha expirado la fecha limite");
        _;
    }

    // ============ CONSTRUCTOR ============
    
    /**
     * @dev Constructor del contrato
     * @param _monthlyRent Renta mensual en tokens
     * @param _rentalMonths Número de meses de alquiler
     * @param _reserveAmount Monto de reserva para opción
     * @param _purchasePrice Precio de compra
     * @param _rentToken Dirección del token ERC-20
     * @param _lastMonthDueDate Timestamp límite para pagar reserva
     * @param _optionExpireDate Timestamp límite para ejecutar compra
     * @param _reserveRefundable Si la reserva es reembolsable
     * @param _tenant Dirección del inquilino
     */
    constructor(
        uint256 _monthlyRent,
        uint256 _rentalMonths,
        uint256 _reserveAmount,
        uint256 _purchasePrice,
        IERC20 _rentToken,
        uint256 _lastMonthDueDate,
        uint256 _optionExpireDate,
        bool _reserveRefundable,
        address _tenant
    ) {
        require(_monthlyRent > 0, "La renta mensual debe ser mayor a 0");
        require(_rentalMonths > 0, "Debe haber al menos 1 mes de alquiler");
        require(_reserveAmount > 0, "La reserva debe ser mayor a 0");
        require(_purchasePrice > 0, "El precio de compra debe ser mayor a 0");
        require(_lastMonthDueDate > block.timestamp, "Fecha limite debe ser futura");
        require(_optionExpireDate > _lastMonthDueDate, "Fecha de expiracion debe ser posterior a la fecha limite");
        require(_tenant != address(0), "Direccion del inquilino invalida");
        require(address(_rentToken) != address(0), "Direccion del token invalida");

        contractInfo = ContractInfo({
            monthlyRent: _monthlyRent,
            rentalMonths: _rentalMonths,
            reserveAmount: _reserveAmount,
            purchasePrice: _purchasePrice,
            rentToken: _rentToken,
            lastMonthDueDate: _lastMonthDueDate,
            optionExpireDate: _optionExpireDate,
            reserveRefundable: _reserveRefundable,
            tenant: _tenant
        });

        currentState = State.Renting;
    }

    // ============ MAIN FUNCTIONS ============
    
    /**
     * @dev Permite al inquilino pagar la renta de un mes específico
     * @param month Número del mes (1-indexado)
     * @param amount Monto a pagar (debe ser exactamente monthlyRent)
     */
    function payRent(uint256 month, uint256 amount) 
        external 
        onlyTenant 
        whenNotPaused 
        nonReentrant 
        inState(State.Renting) 
    {
        require(month >= 1 && month <= contractInfo.rentalMonths, "Mes invalido");
        require(!rentPaid[month], "Renta ya pagada para este mes");
        require(amount == contractInfo.monthlyRent, "Monto incorrecto");
        
        // Verificar que el inquilino tenga suficientes tokens y allowance
        require(
            contractInfo.rentToken.balanceOf(msg.sender) >= amount,
            "Saldo insuficiente"
        );
        require(
            contractInfo.rentToken.allowance(msg.sender, address(this)) >= amount,
            "Allowance insuficiente"
        );

        // Transferir tokens del inquilino al contrato
        contractInfo.rentToken.safeTransferFrom(msg.sender, address(this), amount);
        
        // Actualizar estado
        rentPaid[month] = true;
        totalRentCollected += amount;
        
        // Verificar si es el último mes
        if (month == contractInfo.rentalMonths) {
            lastMonthRentPaid = true;
            _changeState(State.OptionEligible);
        }

        emit RentPaid(month, msg.sender, amount);
    }

    /**
     * @dev Permite al inquilino pagar la reserva para activar la opción de compra
     * Solo disponible en el último mes y antes de la fecha límite
     */
    function payReserve() 
        external 
        onlyTenant 
        whenNotPaused 
        nonReentrant 
        inState(State.OptionEligible) 
        beforeDeadline(contractInfo.lastMonthDueDate) 
    {
        require(!reservePaid, "Reserva ya pagada");
        require(lastMonthRentPaid, "Debe pagar la renta del ultimo mes primero");
        
        uint256 amount = contractInfo.reserveAmount;
        
        // Verificar que el inquilino tenga suficientes tokens y allowance
        require(
            contractInfo.rentToken.balanceOf(msg.sender) >= amount,
            "Saldo insuficiente"
        );
        require(
            contractInfo.rentToken.allowance(msg.sender, address(this)) >= amount,
            "Allowance insuficiente"
        );

        // Transferir tokens del inquilino al contrato
        contractInfo.rentToken.safeTransferFrom(msg.sender, address(this), amount);
        
        // Actualizar estado
        reservePaid = true;
        reserveCollected += amount;

        emit ReserveLocked(msg.sender, amount);
    }

    /**
     * @dev Activa la opción de compra si se cumplen todas las condiciones
     * Solo el inquilino puede llamar esta función
     */
    function activateOptionIfEligible() 
        external 
        onlyTenant 
        whenNotPaused 
        inState(State.OptionEligible) 
        beforeDeadline(contractInfo.lastMonthDueDate) 
    {
        require(reservePaid, "Debe pagar la reserva primero");
        require(lastMonthRentPaid, "Debe pagar la renta del ultimo mes");
        
        _changeState(State.OptionActive);
        emit OptionActivated(block.timestamp);
    }

    /**
     * @dev Ejecuta la compra de la propiedad
     * @param amount Monto a pagar (debe ser purchasePrice - reserveAmount si reserveRefundable es false)
     */
    function executePurchase(uint256 amount) 
        external 
        onlyTenant 
        whenNotPaused 
        nonReentrant 
        inState(State.OptionActive) 
        beforeDeadline(contractInfo.optionExpireDate) 
    {
        uint256 expectedAmount;
        
        if (contractInfo.reserveRefundable) {
            // Si la reserva es reembolsable, debe pagar el precio completo
            expectedAmount = contractInfo.purchasePrice;
        } else {
            // Si la reserva no es reembolsable, se descuenta del precio
            expectedAmount = contractInfo.purchasePrice - contractInfo.reserveAmount;
        }
        
        require(amount == expectedAmount, "Monto incorrecto");
        
        // Verificar que el inquilino tenga suficientes tokens y allowance
        require(
            contractInfo.rentToken.balanceOf(msg.sender) >= amount,
            "Saldo insuficiente"
        );
        require(
            contractInfo.rentToken.allowance(msg.sender, address(this)) >= amount,
            "Allowance insuficiente"
        );

        // Transferir tokens del inquilino al contrato
        contractInfo.rentToken.safeTransferFrom(msg.sender, address(this), amount);
        
        _changeState(State.Purchased);
        emit PurchaseExecuted(msg.sender, amount);
    }

    /**
     * @dev Expira la opción de compra si ha pasado la fecha límite
     * Cualquiera puede llamar esta función
     */
    function expireOption() 
        external 
        inState(State.OptionActive) 
        afterDeadline(contractInfo.optionExpireDate) 
    {
        _changeState(State.OptionExpired);
        emit OptionExpired(block.timestamp);
    }

    /**
     * @dev Permite al propietario retirar fondos acumulados
     */
    function withdraw() 
        external 
        onlyOwner 
        whenNotPaused 
        nonReentrant 
    {
        uint256 availableBalance = contractInfo.rentToken.balanceOf(address(this));
        require(availableBalance > 0, "No hay fondos disponibles para retirar");
        
        // Si la opción expiró y la reserva no es reembolsable, el propietario puede retirar todo
        if (currentState == State.OptionExpired && !contractInfo.reserveRefundable) {
            contractInfo.rentToken.safeTransfer(owner(), availableBalance);
        } else {
            // Solo puede retirar rentas y reservas (no fondos de compra pendientes)
            uint256 withdrawableAmount = totalRentCollected + reserveCollected;
            require(withdrawableAmount > 0, "No hay fondos retirables");
            
            contractInfo.rentToken.safeTransfer(owner(), withdrawableAmount);
        }
    }

    /**
     * @dev Termina el contrato por emergencia
     * @param reason Razón de la terminación
     */
    function terminate(string calldata reason) 
        external 
        onlyOwner 
    {
        _changeState(State.Terminated);
        emit Terminated(reason);
    }

    // ============ VIEW FUNCTIONS ============
    
    /**
     * @dev Retorna el estado actual del contrato
     */
    function getCurrentState() external view returns (State) {
        return currentState;
    }
    
    /**
     * @dev Retorna información completa del contrato
     */
    function getContractInfo() external view returns (ContractInfo memory) {
        return contractInfo;
    }
    
    /**
     * @dev Retorna el balance total del contrato
     */
    function getContractBalance() external view returns (uint256) {
        return contractInfo.rentToken.balanceOf(address(this));
    }
    
    /**
     * @dev Retorna el monto que debe pagar el inquilino para ejecutar la compra
     */
    function getPurchaseAmount() external view returns (uint256) {
        if (contractInfo.reserveRefundable) {
            return contractInfo.purchasePrice;
        } else {
            return contractInfo.purchasePrice - contractInfo.reserveAmount;
        }
    }
    
    /**
     * @dev Verifica si el inquilino puede activar la opción
     */
    function canActivateOption() external view returns (bool) {
        return currentState == State.OptionEligible && 
               reservePaid && 
               lastMonthRentPaid && 
               block.timestamp <= contractInfo.lastMonthDueDate;
    }

    // ============ INTERNAL FUNCTIONS ============
    
    /**
     * @dev Cambia el estado del contrato y emite el evento correspondiente
     * @param newState Nuevo estado del contrato
     */
    function _changeState(State newState) internal {
        State oldState = currentState;
        currentState = newState;
        emit StateChanged(oldState, newState);
    }

    // ============ PAUSABLE OVERRIDES ============
    
    /**
     * @dev Pausa el contrato (solo el propietario)
     */
    function pause() external onlyOwner {
        _pause();
    }
    
    /**
     * @dev Despausa el contrato (solo el propietario)
     */
    function unpause() external onlyOwner {
        _unpause();
    }
}

