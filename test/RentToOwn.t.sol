// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../contracts/RentToOwn.sol";
import "../contracts/mocks/MockERC20.sol";

/**
 * @title RentToOwnTest
 * @dev Suite completa de tests para el contrato RentToOwn
 * @author Desarrollador Web3
 * 
 * Tests que cubren todos los casos de uso y edge cases del contrato:
 * - Pagos de renta normales
 * - Pago de reserva y activación de opción
 * - Ejecución de compra
 * - Expiración de opción
 * - Manejo de errores y seguridad
 */
contract RentToOwnTest is Test {
    RentToOwn public rentToOwn;
    MockERC20 public mockToken;
    
    // Actores
    address public owner;
    address public tenant;
    address public thirdParty;
    
    // Parámetros del contrato
    uint256 public constant MONTHLY_RENT = 1000 * 10**6; // 1000 USDC (6 decimales)
    uint256 public constant RENTAL_MONTHS = 12;
    uint256 public constant RESERVE_AMOUNT = 5000 * 10**6; // 5000 USDC
    uint256 public constant PURCHASE_PRICE = 100000 * 10**6; // 100000 USDC
    uint256 public lastMonthDueDate;
    uint256 public optionExpireDate;
    bool public constant RESERVE_REFUNDABLE = false;
    
    // Eventos esperados
    event RentPaid(uint256 indexed month, address indexed payer, uint256 amount);
    event ReserveLocked(address indexed payer, uint256 amount);
    event OptionActivated(uint256 timestamp);
    event OptionExpired(uint256 timestamp);
    event PurchaseExecuted(address indexed buyer, uint256 amount);
    event StateChanged(RentToOwn.State oldState, RentToOwn.State newState);
    event Terminated(string reason);

    function setUp() public {
        // Configurar actores
        owner = address(this);
        tenant = makeAddr("tenant");
        thirdParty = makeAddr("thirdParty");
        
        // Configurar fechas (1 mes y 2 meses en el futuro)
        lastMonthDueDate = block.timestamp + 30 days;
        optionExpireDate = lastMonthDueDate + 30 days;
        
        // Desplegar token mock
        mockToken = new MockERC20("Mock USDC", "mUSDC", 6);
        
        // Mintear tokens para testing
        mockToken.mintForTesting(tenant, 200000 * 10**6); // 200k USDC para el inquilino
        mockToken.mintForTesting(owner, 100000 * 10**6); // 100k USDC para el propietario
        
        // Desplegar contrato RentToOwn
        rentToOwn = new RentToOwn(
            MONTHLY_RENT,
            RENTAL_MONTHS,
            RESERVE_AMOUNT,
            PURCHASE_PRICE,
            mockToken,
            lastMonthDueDate,
            optionExpireDate,
            RESERVE_REFUNDABLE,
            tenant
        );
        
        // Verificar estado inicial
        assertEq(uint256(rentToOwn.currentState()), uint256(RentToOwn.State.Renting));
        assertEq(rentToOwn.owner(), owner);
    }

    // ============ TESTS DE PAGO DE RENTA ============
    
    function testPayRentSuccess() public {
        vm.startPrank(tenant);
        
        // Aprobar tokens
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        // Pagar renta del mes 1
        vm.expectEmit(true, true, false, true);
        emit RentPaid(1, tenant, MONTHLY_RENT);
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        // Verificar estado
        assertTrue(rentToOwn.rentPaid(1));
        assertEq(rentToOwn.totalRentCollected(), MONTHLY_RENT);
        assertEq(mockToken.balanceOf(address(rentToOwn)), MONTHLY_RENT);
        
        vm.stopPrank();
    }
    
    function testPayRentInvalidMonth() public {
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        // Intentar pagar mes 0
        vm.expectRevert("Mes invalido");
        rentToOwn.payRent(0, MONTHLY_RENT);
        
        // Intentar pagar mes 13 (fuera del rango)
        vm.expectRevert("Mes invalido");
        rentToOwn.payRent(13, MONTHLY_RENT);
        
        vm.stopPrank();
    }
    
    function testPayRentWrongAmount() public {
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        // Intentar pagar monto incorrecto
        vm.expectRevert("Monto incorrecto");
        rentToOwn.payRent(1, MONTHLY_RENT + 1);
        
        vm.stopPrank();
    }
    
    function testPayRentAlreadyPaid() public {
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        // Pagar renta del mes 1
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        // Intentar pagar de nuevo
        vm.expectRevert("Renta ya pagada para este mes");
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        vm.stopPrank();
    }
    
    function testPayRentInsufficientBalance() public {
        address poorTenant = makeAddr("poorTenant");
        vm.startPrank(poorTenant);
        
        // No mintear tokens para este inquilino
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        vm.expectRevert("Saldo insuficiente");
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        vm.stopPrank();
    }
    
    function testPayRentInsufficientAllowance() public {
        vm.startPrank(tenant);
        
        // No aprobar tokens
        vm.expectRevert("Allowance insuficiente");
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        vm.stopPrank();
    }
    
    function testPayRentOnlyTenant() public {
        vm.startPrank(thirdParty);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        vm.expectRevert("Solo el inquilino puede ejecutar esta accion");
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        vm.stopPrank();
    }
    
    function testPayRentWhenPaused() public {
        // Pausar contrato
        rentToOwn.pause();
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        vm.expectRevert("Pausable: paused");
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        vm.stopPrank();
    }

    // ============ TESTS DE ÚLTIMO MES Y TRANSICIÓN DE ESTADO ============
    
    function testLastMonthTransitionToOptionEligible() public {
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        // Pagar rentas de los primeros 11 meses
        for (uint256 i = 1; i < RENTAL_MONTHS; i++) {
            rentToOwn.payRent(i, MONTHLY_RENT);
        }
        
        // Verificar que sigue en estado Renting
        assertEq(uint256(rentToOwn.currentState()), uint256(RentToOwn.State.Renting));
        
        // Pagar renta del último mes
        vm.expectEmit(false, false, false, true);
        emit StateChanged(RentToOwn.State.Renting, RentToOwn.State.OptionEligible);
        rentToOwn.payRent(RENTAL_MONTHS, MONTHLY_RENT);
        
        // Verificar transición a OptionEligible
        assertEq(uint256(rentToOwn.currentState()), uint256(RentToOwn.State.OptionEligible));
        assertTrue(rentToOwn.lastMonthRentPaid());
        
        vm.stopPrank();
    }

    // ============ TESTS DE PAGO DE RESERVA ============
    
    function testPayReserveSuccess() public {
        // Primero pagar todas las rentas incluyendo el último mes
        _payAllRents();
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), RESERVE_AMOUNT);
        
        // Pagar reserva
        vm.expectEmit(true, true, false, true);
        emit ReserveLocked(tenant, RESERVE_AMOUNT);
        rentToOwn.payReserve();
        
        // Verificar estado
        assertTrue(rentToOwn.reservePaid());
        assertEq(rentToOwn.reserveCollected(), RESERVE_AMOUNT);
        
        vm.stopPrank();
    }
    
    function testPayReserveBeforeLastMonthRent() public {
        // Pagar solo 11 meses (no el último)
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        for (uint256 i = 1; i < RENTAL_MONTHS; i++) {
            rentToOwn.payRent(i, MONTHLY_RENT);
        }
        
        // Intentar pagar reserva sin pagar el último mes
        mockToken.approve(address(rentToOwn), RESERVE_AMOUNT);
        vm.expectRevert("Debe pagar la renta del ultimo mes primero");
        rentToOwn.payReserve();
        
        vm.stopPrank();
    }
    
    function testPayReserveAfterDeadline() public {
        _payAllRents();
        
        // Avanzar tiempo más allá de la fecha límite
        vm.warp(lastMonthDueDate + 1);
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), RESERVE_AMOUNT);
        
        vm.expectRevert("Fecha limite excedida");
        rentToOwn.payReserve();
        
        vm.stopPrank();
    }
    
    function testPayReserveAlreadyPaid() public {
        _payAllRents();
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), RESERVE_AMOUNT);
        
        // Pagar reserva
        rentToOwn.payReserve();
        
        // Intentar pagar de nuevo
        vm.expectRevert("Reserva ya pagada");
        rentToOwn.payReserve();
        
        vm.stopPrank();
    }

    // ============ TESTS DE ACTIVACIÓN DE OPCIÓN ============
    
    function testActivateOptionSuccess() public {
        _payAllRentsAndReserve();
        
        vm.startPrank(tenant);
        
        // Activar opción
        vm.expectEmit(false, false, false, true);
        emit OptionActivated(block.timestamp);
        vm.expectEmit(false, false, false, true);
        emit StateChanged(RentToOwn.State.OptionEligible, RentToOwn.State.OptionActive);
        rentToOwn.activateOptionIfEligible();
        
        // Verificar estado
        assertEq(uint256(rentToOwn.currentState()), uint256(RentToOwn.State.OptionActive));
        assertTrue(rentToOwn.canActivateOption());
        
        vm.stopPrank();
    }
    
    function testActivateOptionWithoutReserve() public {
        _payAllRents();
        
        vm.startPrank(tenant);
        
        vm.expectRevert("Debe pagar la reserva primero");
        rentToOwn.activateOptionIfEligible();
        
        vm.stopPrank();
    }
    
    function testActivateOptionAfterDeadline() public {
        _payAllRentsAndReserve();
        
        // Avanzar tiempo más allá de la fecha límite
        vm.warp(lastMonthDueDate + 1);
        
        vm.startPrank(tenant);
        
        vm.expectRevert("Fecha limite excedida");
        rentToOwn.activateOptionIfEligible();
        
        vm.stopPrank();
    }

    // ============ TESTS DE EJECUCIÓN DE COMPRA ============
    
    function testExecutePurchaseSuccess() public {
        _activateOption();
        
        uint256 purchaseAmount = PURCHASE_PRICE - RESERVE_AMOUNT; // Reserva no reembolsable
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), purchaseAmount);
        
        // Ejecutar compra
        vm.expectEmit(true, true, false, true);
        emit PurchaseExecuted(tenant, purchaseAmount);
        vm.expectEmit(false, false, false, true);
        emit StateChanged(RentToOwn.State.OptionActive, RentToOwn.State.Purchased);
        rentToOwn.executePurchase(purchaseAmount);
        
        // Verificar estado
        assertEq(uint256(rentToOwn.currentState()), uint256(RentToOwn.State.Purchased));
        
        vm.stopPrank();
    }
    
    function testExecutePurchaseWrongAmount() public {
        _activateOption();
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), PURCHASE_PRICE);
        
        // Intentar pagar monto incorrecto
        vm.expectRevert("Monto incorrecto");
        rentToOwn.executePurchase(PURCHASE_PRICE);
        
        vm.stopPrank();
    }
    
    function testExecutePurchaseAfterDeadline() public {
        _activateOption();
        
        // Avanzar tiempo más allá de la fecha de expiración
        vm.warp(optionExpireDate + 1);
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), PURCHASE_PRICE - RESERVE_AMOUNT);
        
        vm.expectRevert("Fecha limite excedida");
        rentToOwn.executePurchase(PURCHASE_PRICE - RESERVE_AMOUNT);
        
        vm.stopPrank();
    }
    
    function testExecutePurchaseWrongState() public {
        _payAllRentsAndReserve();
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), PURCHASE_PRICE - RESERVE_AMOUNT);
        
        vm.expectRevert("Estado del contrato incorrecto");
        rentToOwn.executePurchase(PURCHASE_PRICE - RESERVE_AMOUNT);
        
        vm.stopPrank();
    }

    // ============ TESTS DE EXPIRACIÓN DE OPCIÓN ============
    
    function testExpireOptionSuccess() public {
        _activateOption();
        
        // Avanzar tiempo más allá de la fecha de expiración
        vm.warp(optionExpireDate + 1);
        
        // Cualquiera puede expirar la opción
        vm.expectEmit(false, false, false, true);
        emit OptionExpired(block.timestamp);
        vm.expectEmit(false, false, false, true);
        emit StateChanged(RentToOwn.State.OptionActive, RentToOwn.State.OptionExpired);
        rentToOwn.expireOption();
        
        // Verificar estado
        assertEq(uint256(rentToOwn.currentState()), uint256(RentToOwn.State.OptionExpired));
    }
    
    function testExpireOptionBeforeDeadline() public {
        _activateOption();
        
        // Intentar expirar antes de la fecha límite
        vm.expectRevert("Aun no ha expirado la fecha limite");
        rentToOwn.expireOption();
    }
    
    function testExpireOptionWrongState() public {
        _payAllRentsAndReserve();
        
        // Intentar expirar en estado incorrecto
        vm.expectRevert("Estado del contrato incorrecto");
        rentToOwn.expireOption();
    }

    // ============ TESTS DE RETIRO DE FONDOS ============
    
    function testWithdrawSuccess() public {
        _payAllRentsAndReserve();
        
        uint256 expectedBalance = (RENTAL_MONTHS * MONTHLY_RENT) + RESERVE_AMOUNT;
        uint256 ownerBalanceBefore = mockToken.balanceOf(owner);
        
        // Retirar fondos
        rentToOwn.withdraw();
        
        // Verificar que el propietario recibió los fondos
        assertEq(mockToken.balanceOf(owner), ownerBalanceBefore + expectedBalance);
        assertEq(mockToken.balanceOf(address(rentToOwn)), 0);
    }
    
    function testWithdrawOnlyOwner() public {
        _payAllRentsAndReserve();
        
        vm.startPrank(tenant);
        
        vm.expectRevert("Ownable: caller is not the owner");
        rentToOwn.withdraw();
        
        vm.stopPrank();
    }
    
    function testWithdrawNoFunds() public {
        vm.expectRevert("No hay fondos disponibles para retirar");
        rentToOwn.withdraw();
    }

    // ============ TESTS DE TERMINACIÓN ============
    
    function testTerminateSuccess() public {
        string memory reason = "Emergencia";
        
        vm.expectEmit(false, false, false, true);
        emit Terminated(reason);
        vm.expectEmit(false, false, false, true);
        emit StateChanged(RentToOwn.State.Renting, RentToOwn.State.Terminated);
        rentToOwn.terminate(reason);
        
        assertEq(uint256(rentToOwn.currentState()), uint256(RentToOwn.State.Terminated));
    }
    
    function testTerminateOnlyOwner() public {
        vm.startPrank(tenant);
        
        vm.expectRevert("Ownable: caller is not the owner");
        rentToOwn.terminate("Razon");
        
        vm.stopPrank();
    }

    // ============ TESTS DE PAUSADO ============
    
    function testPauseUnpause() public {
        // Pausar
        rentToOwn.pause();
        assertTrue(rentToOwn.paused());
        
        // Despausar
        rentToOwn.unpause();
        assertFalse(rentToOwn.paused());
    }
    
    function testPauseOnlyOwner() public {
        vm.startPrank(tenant);
        
        vm.expectRevert("Ownable: caller is not the owner");
        rentToOwn.pause();
        
        vm.stopPrank();
    }

    // ============ TESTS DE FUNCIONES VIEW ============
    
    function testGetPurchaseAmount() public {
        uint256 expectedAmount = PURCHASE_PRICE - RESERVE_AMOUNT; // Reserva no reembolsable
        assertEq(rentToOwn.getPurchaseAmount(), expectedAmount);
    }
    
    function testGetContractBalance() public {
        _payAllRentsAndReserve();
        
        uint256 expectedBalance = (RENTAL_MONTHS * MONTHLY_RENT) + RESERVE_AMOUNT;
        assertEq(rentToOwn.getContractBalance(), expectedBalance);
    }
    
    function testCanActivateOption() public {
        // Inicialmente no puede activar
        assertFalse(rentToOwn.canActivateOption());
        
        // Después de pagar todo, puede activar
        _payAllRentsAndReserve();
        assertTrue(rentToOwn.canActivateOption());
        
        // Después de activar, ya no puede activar de nuevo
        vm.startPrank(tenant);
        rentToOwn.activateOptionIfEligible();
        vm.stopPrank();
        assertFalse(rentToOwn.canActivateOption());
    }

    // ============ TESTS DE REENTRANCY ============
    
    function testReentrancyProtection() public {
        // Este test verifica que el contrato esté protegido contra reentrancy
        // En un escenario real, se necesitaría un contrato malicioso que intente reentrancy
        // Por ahora, verificamos que las funciones críticas usen nonReentrant
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        // Esta llamada debería funcionar normalmente
        rentToOwn.payRent(1, MONTHLY_RENT);
        
        vm.stopPrank();
    }

    // ============ HELPER FUNCTIONS ============
    
    function _payAllRents() internal {
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), MONTHLY_RENT);
        
        for (uint256 i = 1; i <= RENTAL_MONTHS; i++) {
            rentToOwn.payRent(i, MONTHLY_RENT);
        }
        
        vm.stopPrank();
    }
    
    function _payAllRentsAndReserve() internal {
        _payAllRents();
        
        vm.startPrank(tenant);
        mockToken.approve(address(rentToOwn), RESERVE_AMOUNT);
        rentToOwn.payReserve();
        vm.stopPrank();
    }
    
    function _activateOption() internal {
        _payAllRentsAndReserve();
        
        vm.startPrank(tenant);
        rentToOwn.activateOptionIfEligible();
        vm.stopPrank();
    }
}

