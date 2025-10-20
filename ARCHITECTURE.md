# Arquitectura del Sistema - Alquiler con Opción de Compra

## 📐 Visión General

Este documento describe la arquitectura técnica del sistema de alquiler con opción de compra, incluyendo la interacción entre componentes, flujos de datos y decisiones de diseño.

## 🏗️ Diagrama de Arquitectura

```mermaid
graph TB
    subgraph "Frontend Layer"
        UI[Next.js Frontend]
        Components[React Components]
        Ethers[ethers.js Library]
    end
    
    subgraph "Blockchain Layer"
        Contract[RentToOwn Contract]
        Token[ERC-20 Token]
        Events[Smart Contract Events]
    end
    
    subgraph "Infrastructure"
        MetaMask[MetaMask Wallet]
        RPC[Ethereum RPC]
        Etherscan[Etherscan API]
    end
    
    UI --> Components
    Components --> Ethers
    Ethers --> MetaMask
    MetaMask --> RPC
    RPC --> Contract
    Contract --> Token
    Contract --> Events
    Events --> Ethers
    Ethers --> UI
    
    Contract -.-> Etherscan
```

## 🔄 Máquina de Estados

El contrato inteligente implementa una máquina de estados con 6 estados posibles:

```mermaid
stateDiagram-v2
    [*] --> Renting : Deploy Contract
    
    Renting --> OptionEligible : Last Month Rent Paid
    Renting --> Terminated : Owner Terminates
    
    OptionEligible --> OptionActive : Reserve Paid + Activate
    OptionEligible --> Terminated : Owner Terminates
    OptionEligible --> OptionExpired : Deadline Passed
    
    OptionActive --> Purchased : Purchase Executed
    OptionActive --> OptionExpired : Option Deadline Passed
    OptionActive --> Terminated : Owner Terminates
    
    Purchased --> [*]
    OptionExpired --> [*]
    Terminated --> [*]
```

### Estados del Contrato

| Estado | Descripción | Transiciones Posibles |
|--------|-------------|----------------------|
| `Renting` | Período de alquiler activo | → `OptionEligible`, `Terminated` |
| `OptionEligible` | Elegible para activar opción | → `OptionActive`, `OptionExpired`, `Terminated` |
| `OptionActive` | Opción de compra activa | → `Purchased`, `OptionExpired`, `Terminated` |
| `Purchased` | Propiedad comprada | Estado final |
| `OptionExpired` | Opción expirada | Estado final |
| `Terminated` | Contrato terminado | Estado final |

## 🧩 Componentes del Sistema

### 1. Smart Contract Layer

#### RentToOwn.sol
- **Responsabilidad**: Lógica de negocio principal
- **Patrones**: State Machine, Access Control, Reentrancy Protection
- **Dependencias**: OpenZeppelin libraries

```solidity
// Estructura principal del contrato
contract RentToOwn is ReentrancyGuard, Pausable, Ownable {
    enum State { Renting, OptionEligible, OptionActive, Purchased, OptionExpired, Terminated }
    
    struct ContractInfo {
        uint256 monthlyRent;
        uint256 rentalMonths;
        uint256 reserveAmount;
        uint256 purchasePrice;
        IERC20 rentToken;
        uint256 lastMonthDueDate;
        uint256 optionExpireDate;
        bool reserveRefundable;
        address tenant;
    }
}
```

#### MockERC20.sol
- **Responsabilidad**: Token ERC-20 para testing
- **Funcionalidades**: Mint, Burn, Transfer
- **Uso**: Desarrollo y testing local

### 2. Frontend Layer

#### Arquitectura de Componentes

```
src/
├── components/
│   ├── ContractStatusCard.tsx    # Estado del contrato
│   ├── PayRentForm.tsx          # Formulario de pago de renta
│   ├── PayReserveForm.tsx       # Formulario de pago de reserva
│   ├── ActivateOptionForm.tsx   # Activación de opción
│   └── ExecutePurchaseForm.tsx  # Ejecución de compra
├── lib/
│   ├── ethers.ts               # Configuración Web3
│   └── config.ts              # Configuración del contrato
└── pages/
    └── index.tsx              # Página principal
```

#### ContractManager Class
- **Responsabilidad**: Abstracción de interacción con blockchain
- **Funcionalidades**:
  - Conexión con MetaMask
  - Lectura de datos del contrato
  - Ejecución de transacciones
  - Manejo de eventos

### 3. Testing Layer

#### Estructura de Tests
```
test/
└── RentToOwn.t.sol
    ├── Tests de Pago de Renta
    ├── Tests de Pago de Reserva
    ├── Tests de Activación de Opción
    ├── Tests de Ejecución de Compra
    ├── Tests de Expiración
    ├── Tests de Seguridad
    └── Tests de Edge Cases
```

## 🔄 Flujos de Datos

### 1. Flujo de Pago de Renta

```mermaid
sequenceDiagram
    participant U as Usuario
    participant F as Frontend
    participant C as Contract
    participant T as Token
    
    U->>F: Selecciona mes y confirma pago
    F->>T: Verifica balance y allowance
    F->>T: Approve tokens (si necesario)
    F->>C: payRent(month, amount)
    C->>T: transferFrom(user, contract, amount)
    C->>F: Emit RentPaid event
    F->>U: Muestra confirmación
```

### 2. Flujo de Activación de Opción

```mermaid
sequenceDiagram
    participant U as Usuario
    participant F as Frontend
    participant C as Contract
    
    U->>F: Paga reserva
    F->>C: payReserve()
    C->>F: Emit ReserveLocked event
    
    U->>F: Activa opción
    F->>C: activateOptionIfEligible()
    C->>F: Emit OptionActivated event
    C->>F: StateChanged event
```

### 3. Flujo de Ejecución de Compra

```mermaid
sequenceDiagram
    participant U as Usuario
    participant F as Frontend
    participant C as Contract
    participant T as Token
    
    U->>F: Confirma compra
    F->>T: Verifica balance y allowance
    F->>T: Approve tokens (si necesario)
    F->>C: executePurchase(amount)
    C->>T: transferFrom(user, contract, amount)
    C->>F: Emit PurchaseExecuted event
    C->>F: StateChanged event
    F->>U: Muestra confirmación de compra
```

## 🔐 Seguridad

### Capas de Seguridad Implementadas

1. **Smart Contract Security**
   - ReentrancyGuard: Protección contra ataques de reentrancy
   - Pausable: Capacidad de pausar en emergencias
   - Ownable: Control de acceso administrativo
   - SafeERC20: Manejo seguro de tokens

2. **Frontend Security**
   - Validación de inputs del usuario
   - Verificación de balances antes de transacciones
   - Manejo seguro de claves privadas (MetaMask)

3. **Network Security**
   - Conexión segura a RPC endpoints
   - Verificación de transacciones en blockchain

## 📊 Monitoreo y Eventos

### Eventos del Contrato

```solidity
event RentPaid(uint256 indexed month, address indexed payer, uint256 amount);
event ReserveLocked(address indexed payer, uint256 amount);
event OptionActivated(uint256 timestamp);
event OptionExpired(uint256 timestamp);
event PurchaseExecuted(address indexed buyer, uint256 amount);
event StateChanged(State oldState, State newState);
event Terminated(string reason);
```

### Monitoreo en Frontend

- **Estado en Tiempo Real**: Actualización automática del estado del contrato
- **Notificaciones**: Toast notifications para feedback del usuario
- **Logging**: Console logs para debugging
- **Error Handling**: Manejo robusto de errores de transacciones

## 🚀 Deployment y DevOps

### Pipeline de Despliegue

```mermaid
graph LR
    A[Code Commit] --> B[Run Tests]
    B --> C[Build Contracts]
    C --> D[Deploy to Sepolia]
    D --> E[Verify on Etherscan]
    E --> F[Update Frontend Config]
    F --> G[Deploy Frontend]
```

### Configuración de Redes

- **Local Development**: Anvil (Foundry)
- **Testnet**: Sepolia
- **Mainnet**: Ethereum (futuro)

## 🔧 Configuración y Variables

### Variables de Entorno

```env
# Blockchain
RPC_URL=https://sepolia.infura.io/v3/...
PRIVATE_KEY=0x...
CHAIN_ID=11155111

# Contratos
CONTRACT_ADDRESS=0x...
TOKEN_ADDRESS=0x...

# Parámetros del Negocio
MONTHLY_RENT=1000000000
RENTAL_MONTHS=12
RESERVE_AMOUNT=5000000000
PURCHASE_PRICE=100000000000
RESERVE_REFUNDABLE=false
```

## 📈 Escalabilidad y Optimizaciones

### Optimizaciones Implementadas

1. **Gas Optimization**
   - Uso de `uint256` para operaciones matemáticas
   - Packing de structs cuando es posible
   - Reutilización de variables

2. **Frontend Optimization**
   - Lazy loading de componentes
   - Memoización de datos del contrato
   - Debouncing de actualizaciones

3. **Network Optimization**
   - Batch de llamadas RPC
   - Caching de datos del contrato
   - Optimistic updates

## 🔮 Consideraciones Futuras

### Mejoras Planificadas

1. **Escalabilidad**
   - Soporte para múltiples propiedades
   - Factory pattern para nuevos contratos
   - Batch operations

2. **Funcionalidades**
   - Integración con oráculos de precios
   - Sistema de reputación
   - Notificaciones push

3. **Técnicas**
   - Upgradeable contracts
   - Layer 2 integration
   - Cross-chain compatibility

---

Esta arquitectura proporciona una base sólida y escalable para el sistema de alquiler con opción de compra, con énfasis en seguridad, usabilidad y mantenibilidad.

