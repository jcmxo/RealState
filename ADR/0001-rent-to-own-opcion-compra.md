# ADR-0001: Decisión de Diseño - Sistema de Alquiler con Opción de Compra

## 📋 Información del ADR

- **Número**: ADR-0001
- **Título**: Sistema de Alquiler con Opción de Compra
- **Fecha**: 2024-10-20
- **Estado**: Aceptado
- **Decisor**: Equipo de Desarrollo Web3
- **Consultores**: Stakeholders del Negocio

## 🎯 Contexto

Necesitamos diseñar un sistema descentralizado para gestionar contratos de alquiler con opción de compra de vivienda. El sistema debe ser transparente, seguro y automatizado, eliminando la necesidad de intermediarios tradicionales.

### Requisitos del Negocio

1. **Gestión de Alquiler**: El inquilino paga rentas mensuales en tokens ERC-20
2. **Opción de Compra**: En el último mes, el inquilino puede pagar una reserva para activar la opción
3. **Ejecución de Compra**: Una vez activada la opción, puede comprar la propiedad dentro del plazo
4. **Transparencia**: Todas las transacciones deben ser visibles en blockchain
5. **Seguridad**: Protección contra fraudes y manipulaciones

### Restricciones Técnicas

- Debe funcionar en Ethereum (y testnets)
- Solo pagos en tokens ERC-20 (no efectivo)
- Máxima seguridad y transparencia
- Interfaz de usuario intuitiva

## 🔄 Opciones Consideradas

### Opción A: Sistema Centralizado Tradicional

**Descripción**: Sistema web tradicional con base de datos centralizada y pagos fiat.

**Pros**:
- Desarrollo más simple
- Menor complejidad técnica
- Integración con sistemas bancarios existentes

**Contras**:
- Requiere confianza en intermediarios
- Costos de transacción altos
- Falta de transparencia
- Vulnerable a censura
- No aprovecha las ventajas de blockchain

### Opción B: Sistema Híbrido (Blockchain + Off-chain)

**Descripción**: Lógica de negocio en blockchain, pero pagos y datos sensibles off-chain.

**Pros**:
- Balance entre descentralización y eficiencia
- Menores costos de gas
- Flexibilidad en tipos de pago

**Contras**:
- Complejidad adicional
- Puntos de falla centralizados
- Menor transparencia
- Confusión sobre qué está en blockchain

### Opción C: Sistema Completamente Descentralizado (Elegida)

**Descripción**: Todo el sistema en blockchain con pagos exclusivamente en tokens ERC-20.

**Pros**:
- Máxima transparencia
- Sin intermediarios
- Inmutabilidad de registros
- Resistente a censura
- Aprovecha completamente las ventajas de Web3

**Contras**:
- Mayor complejidad de desarrollo
- Costos de gas
- Dependencia de la red Ethereum
- Curva de aprendizaje para usuarios

## ✅ Decisión

**Elegimos la Opción C: Sistema Completamente Descentralizado**

### Justificación

1. **Alineación con Objetivos**: Cumple perfectamente con el objetivo de crear un sistema transparente y sin intermediarios
2. **Ventaja Competitiva**: Ofrece características únicas que no son posibles en sistemas tradicionales
3. **Futuro-Proof**: Se alinea con la tendencia hacia la descentralización
4. **Transparencia Total**: Todas las transacciones son visibles y verificables
5. **Seguridad**: Aprovecha la seguridad criptográfica de Ethereum

## 🏗️ Consecuencias de la Decisión

### Positivas

- **Transparencia Completa**: Todas las transacciones son públicas y verificables
- **Sin Intermediarios**: Eliminación de costos y puntos de falla
- **Inmutabilidad**: Los registros no pueden ser alterados
- **Programabilidad**: Lógica de negocio automatizada y sin errores humanos
- **Global**: Accesible desde cualquier parte del mundo
- **Interoperabilidad**: Compatible con el ecosistema DeFi

### Negativas

- **Complejidad Técnica**: Mayor dificultad de desarrollo y mantenimiento
- **Costos de Gas**: Transacciones tienen costo en ETH
- **Dependencia de Red**: Vulnerable a problemas de la red Ethereum
- **Curva de Aprendizaje**: Usuarios necesitan entender Web3
- **Irreversibilidad**: Errores en el código pueden ser costosos

### Riesgos

- **Vulnerabilidades de Smart Contracts**: Código malicioso o errores pueden ser explotados
- **Volatilidad de Gas**: Costos de transacción pueden variar significativamente
- **Adopción**: Usuarios pueden resistirse a usar tecnología blockchain
- **Regulación**: Cambios regulatorios pueden afectar el sistema

## 🔧 Implementación

### Arquitectura Técnica

1. **Smart Contract Principal**: `RentToOwn.sol`
   - Máquina de estados para gestionar el flujo
   - Funciones para pagos de renta, reserva y compra
   - Eventos para transparencia

2. **Token ERC-20**: Para todos los pagos
   - USDC en mainnet/testnet
   - MockERC20 para desarrollo local

3. **Frontend Web3**: Next.js + ethers.js
   - Interfaz intuitiva para usuarios
   - Integración con MetaMask
   - Visualización de estados y transacciones

4. **Testing Exhaustivo**: Foundry
   - Cobertura ≥90%
   - Tests de seguridad
   - Simulación de escenarios

### Decisiones de Diseño Específicas

#### 1. Máquina de Estados

**Decisión**: Implementar una máquina de estados explícita con 6 estados.

**Justificación**: 
- Claridad en el flujo del proceso
- Prevención de estados inválidos
- Facilita testing y debugging

#### 2. Solo Tokens ERC-20

**Decisión**: No aceptar pagos en efectivo o fuera de blockchain.

**Justificación**:
- Consistencia con la filosofía descentralizada
- Transparencia total de pagos
- Integración con ecosistema DeFi

#### 3. Reserva No Reembolsable por Defecto

**Decisión**: La reserva no es reembolsable por defecto, pero es configurable.

**Justificación**:
- Incentiva la ejecución de la compra
- Reduce complejidad del contrato
- Flexibilidad para diferentes casos de uso

#### 4. Funciones de Emergencia

**Decisión**: Implementar funciones de pausa y terminación.

**Justificación**:
- Protección contra vulnerabilidades
- Cumplimiento legal
- Gestión de situaciones excepcionales

## 📊 Métricas de Éxito

### Técnicas

- **Cobertura de Tests**: ≥90%
- **Gas Efficiency**: Optimización de costos de transacción
- **Uptime**: 99.9% de disponibilidad
- **Security**: 0 vulnerabilidades críticas

### Negocio

- **Adopción**: Número de contratos desplegados
- **Volumen**: Valor total de transacciones
- **Satisfacción**: Feedback de usuarios
- **Eficiencia**: Reducción de costos vs sistemas tradicionales

## 🔄 Revisión y Actualización

### Frecuencia de Revisión

- **Trimestral**: Revisión de métricas y feedback
- **Anual**: Evaluación completa de la decisión
- **Ad-hoc**: En caso de cambios regulatorios o técnicos significativos

### Criterios para Cambio

- Cambios regulatorios que afecten la viabilidad
- Vulnerabilidades de seguridad críticas
- Feedback negativo significativo de usuarios
- Avances tecnológicos que ofrezcan alternativas superiores

## 📚 Referencias

- [Whitepaper de Ethereum](https://ethereum.org/en/whitepaper/)
- [Estándar ERC-20](https://eips.ethereum.org/EIPS/eip-20)
- [OpenZeppelin Security](https://docs.openzeppelin.com/contracts/4.x/)
- [Foundry Testing Framework](https://book.getfoundry.sh/)

## 👥 Participantes

- **Decisor Principal**: Equipo de Desarrollo Web3
- **Consultores**: 
  - Stakeholders del Negocio
  - Expertos en Seguridad Blockchain
  - Usuarios Potenciales
- **Revisores**: 
  - Arquitecto de Software
  - Auditor de Seguridad
  - Abogado Especializado en Blockchain

---

**Fecha de Aprobación**: 2024-10-20  
**Próxima Revisión**: 2025-01-20  
**Estado**: ✅ Aceptado

