// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../contracts/RentToOwn.sol";
import "../contracts/mocks/MockERC20.sol";

/**
 * @title DeployScript
 * @dev Script de despliegue para el contrato RentToOwn
 * @author Desarrollador Web3
 * 
 * Este script despliega el contrato RentToOwn y opcionalmente un MockERC20
 * para testing en redes de prueba.
 */
contract DeployScript is Script {
    // Variables de entorno
    string private constant RPC_URL = "RPC_URL";
    string private constant PRIVATE_KEY = "PRIVATE_KEY";
    string private constant ERC20_ADDRESS = "ERC20_ADDRESS";
    string private constant OWNER_ADDRESS = "OWNER_ADDRESS";
    string private constant TENANT_ADDRESS = "TENANT_ADDRESS";
    string private constant MONTHLY_RENT = "MONTHLY_RENT";
    string private constant RENTAL_MONTHS = "RENTAL_MONTHS";
    string private constant RESERVE_AMOUNT = "RESERVE_AMOUNT";
    string private constant PURCHASE_PRICE = "PURCHASE_PRICE";
    string private constant RESERVE_REFUNDABLE = "RESERVE_REFUNDABLE";

    function run() external {
        // Obtener variables de entorno
        string memory rpcUrl = vm.envOr(RPC_URL, string("http://127.0.0.1:8545"));
        uint256 deployerPrivateKey = vm.envOr(PRIVATE_KEY, uint256(0));
        address erc20Address = vm.envOr(ERC20_ADDRESS, address(0));
        address ownerAddress = vm.envOr(OWNER_ADDRESS, address(0));
        address tenantAddress = vm.envOr(TENANT_ADDRESS, address(0));
        
        // Parámetros del contrato con valores por defecto
        uint256 monthlyRent = vm.envOr(MONTHLY_RENT, uint256(1000 * 10**6)); // 1000 USDC
        uint256 rentalMonths = vm.envOr(RENTAL_MONTHS, uint256(12));
        uint256 reserveAmount = vm.envOr(RESERVE_AMOUNT, uint256(5000 * 10**6)); // 5000 USDC
        uint256 purchasePrice = vm.envOr(PURCHASE_PRICE, uint256(100000 * 10**6)); // 100000 USDC
        bool reserveRefundable = vm.envOr(RESERVE_REFUNDABLE, bool(false));
        
        // Calcular fechas
        uint256 lastMonthDueDate = block.timestamp + (rentalMonths * 30 days);
        uint256 optionExpireDate = lastMonthDueDate + 30 days;
        
        console.log("=== INFORMACIÓN DE DESPLIEGUE ===");
        console.log("RPC URL:", rpcUrl);
        console.log("Owner Address:", ownerAddress);
        console.log("Tenant Address:", tenantAddress);
        console.log("Monthly Rent:", monthlyRent);
        console.log("Rental Months:", rentalMonths);
        console.log("Reserve Amount:", reserveAmount);
        console.log("Purchase Price:", purchasePrice);
        console.log("Reserve Refundable:", reserveRefundable);
        console.log("Last Month Due Date:", lastMonthDueDate);
        console.log("Option Expire Date:", optionExpireDate);
        console.log("================================");

        vm.startBroadcast(deployerPrivateKey);

        IERC20 rentToken;
        
        // Si no se proporciona dirección de token, desplegar MockERC20
        if (erc20Address == address(0)) {
            console.log("Desplegando MockERC20...");
            MockERC20 mockToken = new MockERC20("Mock USDC", "mUSDC", 6);
            rentToken = IERC20(address(mockToken));
            
            // Mintear tokens para testing
            mockToken.mintForTesting(tenantAddress, 200000 * 10**6);
            mockToken.mintForTesting(ownerAddress, 100000 * 10**6);
            
            console.log("MockERC20 desplegado en:", address(mockToken));
        } else {
            rentToken = IERC20(erc20Address);
            console.log("Usando token ERC-20 existente:", erc20Address);
        }

        // Desplegar contrato RentToOwn
        console.log("Desplegando RentToOwn...");
        RentToOwn rentToOwn = new RentToOwn(
            monthlyRent,
            rentalMonths,
            reserveAmount,
            purchasePrice,
            rentToken,
            lastMonthDueDate,
            optionExpireDate,
            reserveRefundable,
            tenantAddress
        );

        vm.stopBroadcast();

        // Imprimir información del despliegue
        console.log("=== DESPLIEGUE COMPLETADO ===");
        console.log("RentToOwn Address:", address(rentToOwn));
        console.log("Token Address:", address(rentToken));
        console.log("Owner:", rentToOwn.owner());
        console.log("Tenant:", rentToOwn.contractInfo().tenant);
        console.log("Current State:", uint256(rentToOwn.currentState()));
        console.log("=============================");

        // Generar comandos para verificación en Etherscan (si aplica)
        if (keccak256(abi.encodePacked(rpcUrl)) != keccak256(abi.encodePacked("http://127.0.0.1:8545"))) {
            console.log("=== COMANDOS DE VERIFICACIÓN ===");
            console.log("Para verificar el contrato RentToOwn en Etherscan:");
            console.log("forge verify-contract", address(rentToOwn), "RentToOwn", "--chain-id", vm.envOr("CHAIN_ID", uint256(11155111)), "--etherscan-api-key", "$ETHERSCAN_API_KEY");
            
            if (erc20Address == address(0)) {
                console.log("Para verificar el contrato MockERC20 en Etherscan:");
                console.log("forge verify-contract", address(rentToken), "MockERC20", "--chain-id", vm.envOr("CHAIN_ID", uint256(11155111)), "--etherscan-api-key", "$ETHERSCAN_API_KEY");
            }
            console.log("===============================");
        }

        // Guardar ABI y direcciones para el frontend
        _saveDeploymentInfo(address(rentToOwn), address(rentToken), rpcUrl);
    }

    /**
     * @dev Guarda información del despliegue en archivos para el frontend
     */
    function _saveDeploymentInfo(
        address rentToOwnAddress,
        address tokenAddress,
        string memory rpcUrl
    ) internal {
        // Crear archivo de configuración para el frontend
        string memory configContent = string(abi.encodePacked(
            "export const CONTRACT_ADDRESS = '", vm.toString(rentToOwnAddress), "';\n",
            "export const TOKEN_ADDRESS = '", vm.toString(tokenAddress), "';\n",
            "export const RPC_URL = '", rpcUrl, "';\n"
        ));
        
        vm.writeFile("frontend/src/lib/config.ts", configContent);
        console.log("Configuración guardada en frontend/src/lib/config.ts");
    }
}

