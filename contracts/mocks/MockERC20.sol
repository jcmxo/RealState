// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title MockERC20
 * @dev Token ERC-20 mock para testing local
 * @author Desarrollador Web3
 * 
 * Este contrato simula un token ERC-20 (como USDC) para testing.
 * Permite mintear tokens a cualquier dirección para facilitar las pruebas.
 */
contract MockERC20 is ERC20, Ownable {
    uint8 private _decimals;
    
    /**
     * @dev Constructor del token mock
     * @param name Nombre del token
     * @param symbol Símbolo del token
     * @param decimals Número de decimales (6 para USDC)
     */
    constructor(
        string memory name,
        string memory symbol,
        uint8 decimals_
    ) ERC20(name, symbol) {
        _decimals = decimals_;
    }
    
    /**
     * @dev Retorna el número de decimales del token
     */
    function decimals() public view virtual override returns (uint8) {
        return _decimals;
    }
    
    /**
     * @dev Permite al owner mintear tokens a cualquier dirección
     * @param to Dirección que recibirá los tokens
     * @param amount Cantidad de tokens a mintear
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
    
    /**
     * @dev Permite a cualquier dirección mintear tokens (solo para testing)
     * @param to Dirección que recibirá los tokens
     * @param amount Cantidad de tokens a mintear
     */
    function mintForTesting(address to, uint256 amount) external {
        _mint(to, amount);
    }
    
    /**
     * @dev Permite a cualquier dirección quemar sus propios tokens
     * @param amount Cantidad de tokens a quemar
     */
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
}

