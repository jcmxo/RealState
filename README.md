# Alquiler con Opción de Compra - Aplicación Web3

Una aplicación descentralizada (dApp) completa para gestionar contratos de alquiler con opción de compra de vivienda, construida con Solidity y Next.js.

## 📋 Descripción del Negocio

Este proyecto implementa un sistema de **alquiler con opción de compra** donde:

1. **Período de Alquiler**: El inquilino paga rentas mensuales en tokens ERC-20 (ej: USDC)
2. **Opción de Compra**: En el último mes, el inquilino puede pagar una reserva para activar la opción
3. **Ejecución de Compra**: Una vez activada la opción, puede comprar la propiedad dentro del plazo establecido

### Flujo del Proceso

```
Alquiler → Opción Elegible → Opción Activa → Comprado
    ↓           ↓              ↓
Terminado   Expirado      Expirado
```

## 🏗️ Arquitectura Técnica

### Smart Contract (Solidity)
- **Contrato Principal**: `RentToOwn.sol`
- **Token Mock**: `MockERC20.sol` para testing
- **Patrón**: Máquina de estados con 6 estados posibles
- **Seguridad**: OpenZeppelin (ReentrancyGuard, Pausable, Ownable, SafeERC20)

### Frontend (Next.js + TypeScript)
- **Framework**: Next.js 14 con TypeScript
- **Styling**: Tailwind CSS
- **Web3**: ethers.js v6
- **UI Components**: React con componentes modulares

### Testing & Deployment
- **Testing**: Foundry con cobertura ≥90%
- **Deployment**: Scripts automatizados para Sepolia
- **Verificación**: Etherscan integration

## 🚀 Instalación y Configuración

### Prerrequisitos

- Node.js 18+ y npm
- Foundry (para smart contracts)
- MetaMask instalado
- Cuenta en Sepolia testnet con ETH para gas

### 1. Clonar el Repositorio

```bash
git clone <repository-url>
cd real-estate-rent-to-own
```

### 2. Instalar Dependencias

```bash
# Instalar dependencias del proyecto principal
npm install

# Instalar dependencias del frontend
npm run frontend:install
```

### 3. Configurar Variables de Entorno

Copia el archivo de ejemplo y configura las variables:

```bash
cp env.example .env
```

Edita `.env` con tus valores:

```env
# Configuración de red
RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY
PRIVATE_KEY=your_private_key_here

# Direcciones de contrato
ERC20_ADDRESS=0x... # Dirección del token ERC-20 en Sepolia
OWNER_ADDRESS=0x... # Dirección del propietario
TENANT_ADDRESS=0x... # Dirección del inquilino

# Configuración del contrato
MONTHLY_RENT=1000000000 # 1000 USDC (6 decimales)
RENTAL_MONTHS=12 # 12 meses de alquiler
RESERVE_AMOUNT=5000000000 # 5000 USDC de reserva
PURCHASE_PRICE=100000000000 # 100000 USDC precio de compra
RESERVE_REFUNDABLE=false # Si la reserva es reembolsable

# API Keys
INFURA_API_KEY=your_infura_key_here
ETHERSCAN_API_KEY=your_etherscan_key_here
```

## 🧪 Testing

### Ejecutar Tests

```bash
# Compilar contratos
npm run build

# Ejecutar todos los tests
npm run test

# Ejecutar tests con cobertura
npm run test:coverage

# Ejecutar tests con output detallado
forge test -vvv
```

### Casos de Prueba Cubiertos

- ✅ Pagos de renta normales (meses 1-11)
- ✅ Transición al último mes y estado OptionEligible
- ✅ Pago de reserva en plazo y fuera de plazo
- ✅ Activación de opción con y sin requisitos
- ✅ Ejecución de compra exitosa y fallida
- ✅ Expiración de opción
- ✅ Manejo de reservas reembolsables y no reembolsables
- ✅ Funciones de pausa y terminación
- ✅ Validaciones de roles y permisos
- ✅ Protección contra reentrancy

## 🚀 Despliegue

### Despliegue Local (Anvil)

```bash
# Iniciar nodo local
anvil

# En otra terminal, desplegar
npm run deploy:local
```

### Despliegue a Sepolia

```bash
# Desplegar a Sepolia
npm run deploy:sepolia
```

El script de despliegue:
1. Despliega MockERC20 si no se proporciona ERC20_ADDRESS
2. Despliega el contrato RentToOwn
3. Mintea tokens para testing
4. Genera comandos de verificación en Etherscan
5. Actualiza la configuración del frontend

### Verificación en Etherscan

```bash
# Verificar contrato principal
forge verify-contract <CONTRACT_ADDRESS> RentToOwn --chain-id 11155111 --etherscan-api-key $ETHERSCAN_API_KEY

# Verificar token mock (si aplica)
forge verify-contract <TOKEN_ADDRESS> MockERC20 --chain-id 11155111 --etherscan-api-key $ETHERSCAN_API_KEY
```

## 🖥️ Frontend

### Desarrollo Local

```bash
# Iniciar servidor de desarrollo
npm run frontend:dev
```

Visita `http://localhost:3000` para ver la aplicación.

### Funcionalidades del Frontend

- **Conexión con MetaMask**: Integración completa con wallet
- **Estado del Contrato**: Visualización en tiempo real del estado
- **Formularios de Pago**: Interfaces para pagar renta y reserva
- **Activación de Opción**: Botón para activar opción de compra
- **Ejecución de Compra**: Formulario para completar la compra
- **Validaciones**: Verificación de saldos, allowances y permisos
- **Notificaciones**: Toast notifications para feedback del usuario

### Build de Producción

```bash
# Construir para producción
npm run frontend:build

# Iniciar servidor de producción
npm run frontend:start
```

## 📖 Guía de Uso

### Para Inquilinos

1. **Conectar Wallet**: Conecta MetaMask y asegúrate de tener tokens suficientes
2. **Pagar Rentas**: Usa el formulario "Pagar Renta" para cada mes
3. **Pagar Reserva**: En el último mes, paga la reserva antes de la fecha límite
4. **Activar Opción**: Una vez pagada la reserva, activa tu opción de compra
5. **Ejecutar Compra**: Completa la compra pagando el monto restante

### Para Propietarios

1. **Monitorear Estado**: Revisa el estado del contrato y pagos recibidos
2. **Retirar Fondos**: Usa la función withdraw para retirar rentas y reservas
3. **Gestionar Emergencias**: Puedes pausar o terminar el contrato si es necesario

## 🔧 Comandos Útiles

```bash
# Instalar dependencias
npm install
npm run frontend:install

# Compilar contratos
npm run build

# Ejecutar tests
npm run test
npm run test:coverage

# Desplegar
npm run deploy:local
npm run deploy:sepolia

# Frontend
npm run frontend:dev
npm run frontend:build
npm run frontend:start

# Verificar tipos TypeScript
npm run type-check
```

## 📁 Estructura del Proyecto

```
real-estate-rent-to-own/
├── contracts/
│   ├── RentToOwn.sol          # Contrato principal
│   └── mocks/
│       └── MockERC20.sol      # Token mock para testing
├── script/
│   └── Deploy.s.sol           # Script de despliegue
├── test/
│   └── RentToOwn.t.sol        # Tests completos
├── frontend/
│   ├── src/
│   │   ├── components/        # Componentes React
│   │   ├── lib/              # Utilidades y configuración
│   │   ├── pages/            # Páginas Next.js
│   │   └── styles/           # Estilos CSS
│   ├── package.json
│   └── next.config.js
├── ADR/                      # Decisiones de arquitectura
├── foundry.toml              # Configuración Foundry
├── package.json              # Scripts del proyecto
└── README.md
```

## 🔒 Seguridad

Este proyecto implementa múltiples capas de seguridad:

- **ReentrancyGuard**: Protección contra ataques de reentrancy
- **Pausable**: Capacidad de pausar el contrato en emergencias
- **Ownable**: Control de acceso para funciones administrativas
- **SafeERC20**: Manejo seguro de tokens ERC-20
- **Validaciones Estrictas**: Verificación de montos, fechas y roles
- **Tests Exhaustivos**: Cobertura completa de casos edge

Ver [SECURITY.md](./SECURITY.md) para más detalles.

## 📚 Documentación Adicional

- [ARCHITECTURE.md](./ARCHITECTURE.md) - Arquitectura detallada del sistema
- [SECURITY.md](./SECURITY.md) - Análisis de seguridad y mitigaciones
- [ADR/0001-rent-to-own-opcion-compra.md](./ADR/0001-rent-to-own-opcion-compra.md) - Decisiones de diseño

## 🤝 Contribución

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📄 Licencia

Este proyecto está bajo la Licencia MIT. Ver [LICENSE](./LICENSE) para más detalles.

## 🆘 Soporte

Si tienes problemas o preguntas:

1. Revisa la documentación en este README
2. Consulta los archivos de documentación adicional
3. Abre un issue en el repositorio
4. Verifica que tengas todas las dependencias instaladas correctamente

## 🎯 Roadmap

- [ ] Integración con más tokens ERC-20
- [ ] Dashboard para propietarios
- [ ] Notificaciones push para fechas límite
- [ ] Integración con oráculos de precios
- [ ] Soporte para múltiples propiedades
- [ ] Sistema de reputación y calificaciones

---

**Desarrollado con ❤️ para la comunidad Web3**

