#!/bin/bash

# Script de verificación del setup del proyecto
# Verifica que todos los componentes estén correctamente configurados

set -e

echo "🔍 Verificando setup del proyecto de Alquiler con Opción de Compra..."
echo ""

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Función para imprimir mensajes
print_status() {
    if [ $2 -eq 0 ]; then
        echo -e "${GREEN}✅ $1${NC}"
    else
        echo -e "${RED}❌ $1${NC}"
    fi
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Verificar que estamos en el directorio correcto
if [ ! -f "foundry.toml" ]; then
    echo -e "${RED}❌ No se encontró foundry.toml. Ejecuta este script desde la raíz del proyecto.${NC}"
    exit 1
fi

echo "📁 Verificando estructura de archivos..."

# Verificar archivos principales
files=(
    "contracts/RentToOwn.sol"
    "contracts/mocks/MockERC20.sol"
    "test/RentToOwn.t.sol"
    "script/Deploy.s.sol"
    "frontend/package.json"
    "frontend/src/pages/index.tsx"
    "README.md"
    "ARCHITECTURE.md"
    "SECURITY.md"
    "ADR/0001-rent-to-own-opcion-compra.md"
    "LICENSE"
    "Makefile"
)

for file in "${files[@]}"; do
    if [ -f "$file" ]; then
        print_status "Archivo $file existe" 0
    else
        print_status "Archivo $file NO existe" 1
    fi
done

echo ""
echo "🔧 Verificando dependencias..."

# Verificar Node.js
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    print_status "Node.js instalado: $NODE_VERSION" 0
else
    print_status "Node.js NO instalado" 1
fi

# Verificar npm
if command -v npm &> /dev/null; then
    NPM_VERSION=$(npm --version)
    print_status "npm instalado: $NPM_VERSION" 0
else
    print_status "npm NO instalado" 1
fi

# Verificar Foundry
if command -v forge &> /dev/null; then
    FORGE_VERSION=$(forge --version | head -n1)
    print_status "Foundry instalado: $FORGE_VERSION" 0
else
    print_status "Foundry NO instalado" 1
    print_warning "Instala Foundry desde: https://book.getfoundry.sh/getting-started/installation"
fi

echo ""
echo "📦 Verificando instalación de dependencias..."

# Verificar node_modules del proyecto principal
if [ -d "node_modules" ]; then
    print_status "Dependencias del proyecto principal instaladas" 0
else
    print_status "Dependencias del proyecto principal NO instaladas" 1
    print_warning "Ejecuta: npm install"
fi

# Verificar node_modules del frontend
if [ -d "frontend/node_modules" ]; then
    print_status "Dependencias del frontend instaladas" 0
else
    print_status "Dependencias del frontend NO instaladas" 1
    print_warning "Ejecuta: cd frontend && npm install"
fi

echo ""
echo "🧪 Verificando compilación..."

# Intentar compilar contratos
if command -v forge &> /dev/null; then
    if forge build &> /dev/null; then
        print_status "Contratos compilan correctamente" 0
    else
        print_status "Error al compilar contratos" 1
        print_warning "Ejecuta: forge build para ver errores detallados"
    fi
else
    print_warning "No se puede verificar compilación sin Foundry"
fi

echo ""
echo "🔐 Verificando configuración de entorno..."

# Verificar archivo .env
if [ -f ".env" ]; then
    print_status "Archivo .env existe" 0
    
    # Verificar variables importantes
    if grep -q "RPC_URL=" .env && grep -q "PRIVATE_KEY=" .env; then
        print_status "Variables de entorno básicas configuradas" 0
    else
        print_warning "Algunas variables de entorno pueden no estar configuradas"
    fi
else
    print_status "Archivo .env NO existe" 1
    print_warning "Copia env.example a .env y configura las variables"
fi

# Verificar archivo .env del frontend
if [ -f "frontend/.env.local" ]; then
    print_status "Archivo .env.local del frontend existe" 0
else
    print_warning "Archivo .env.local del frontend no existe"
    print_warning "Copia frontend/env.local.example a frontend/.env.local"
fi

echo ""
echo "📋 Resumen de verificación:"

# Contar archivos existentes
EXISTING_FILES=0
TOTAL_FILES=${#files[@]}

for file in "${files[@]}"; do
    if [ -f "$file" ]; then
        ((EXISTING_FILES++))
    fi
done

echo "Archivos principales: $EXISTING_FILES/$TOTAL_FILES"

# Verificar herramientas
TOOLS_INSTALLED=0
TOTAL_TOOLS=3

if command -v node &> /dev/null; then ((TOOLS_INSTALLED++)); fi
if command -v npm &> /dev/null; then ((TOOLS_INSTALLED++)); fi
if command -v forge &> /dev/null; then ((TOOLS_INSTALLED++)); fi

echo "Herramientas instaladas: $TOOLS_INSTALLED/$TOTAL_TOOLS"

echo ""
if [ $EXISTING_FILES -eq $TOTAL_FILES ] && [ $TOOLS_INSTALLED -eq $TOTAL_TOOLS ]; then
    echo -e "${GREEN}🎉 ¡Setup verificado correctamente! El proyecto está listo para usar.${NC}"
    echo ""
    echo "Próximos pasos:"
    echo "1. Configura las variables de entorno en .env"
    echo "2. Ejecuta: make install"
    echo "3. Ejecuta: make test"
    echo "4. Ejecuta: make deploy-local"
    echo "5. Ejecuta: make frontend-dev"
else
    echo -e "${YELLOW}⚠️  Setup incompleto. Revisa los elementos marcados con ❌${NC}"
    echo ""
    echo "Para completar el setup:"
    echo "1. Instala las herramientas faltantes"
    echo "2. Ejecuta: npm install"
    echo "3. Ejecuta: cd frontend && npm install"
    echo "4. Configura los archivos de entorno"
fi

echo ""
echo "📚 Para más información, consulta el README.md"

