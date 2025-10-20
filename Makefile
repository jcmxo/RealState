# Makefile para el proyecto de Alquiler con Opción de Compra

.PHONY: help install build test test-coverage deploy-local deploy-sepolia frontend-install frontend-dev frontend-build clean

# Variables
CONTRACT_ADDRESS ?= ""
TOKEN_ADDRESS ?= ""

# Ayuda
help:
	@echo "Comandos disponibles:"
	@echo "  install          - Instalar dependencias del proyecto"
	@echo "  build            - Compilar contratos"
	@echo "  test             - Ejecutar tests"
	@echo "  test-coverage    - Ejecutar tests con cobertura"
	@echo "  deploy-local     - Desplegar a red local"
	@echo "  deploy-sepolia   - Desplegar a Sepolia"
	@echo "  frontend-install - Instalar dependencias del frontend"
	@echo "  frontend-dev     - Iniciar servidor de desarrollo del frontend"
	@echo "  frontend-build   - Construir frontend para producción"
	@echo "  clean            - Limpiar archivos generados"

# Instalar dependencias
install:
	@echo "Instalando dependencias..."
	npm install
	@echo "Dependencias instaladas correctamente"

# Compilar contratos
build:
	@echo "Compilando contratos..."
	forge build
	@echo "Contratos compilados correctamente"

# Ejecutar tests
test:
	@echo "Ejecutando tests..."
	forge test -vvv
	@echo "Tests completados"

# Ejecutar tests con cobertura
test-coverage:
	@echo "Ejecutando tests con cobertura..."
	forge coverage
	@echo "Cobertura de tests completada"

# Desplegar a red local
deploy-local:
	@echo "Desplegando a red local..."
	forge script script/Deploy.s.sol --rpc-url local --broadcast
	@echo "Despliegue local completado"

# Desplegar a Sepolia
deploy-sepolia:
	@echo "Desplegando a Sepolia..."
	forge script script/Deploy.s.sol --rpc-url sepolia --broadcast --verify
	@echo "Despliegue a Sepolia completado"

# Instalar dependencias del frontend
frontend-install:
	@echo "Instalando dependencias del frontend..."
	cd frontend && npm install
	@echo "Dependencias del frontend instaladas"

# Iniciar servidor de desarrollo del frontend
frontend-dev:
	@echo "Iniciando servidor de desarrollo del frontend..."
	cd frontend && npm run dev

# Construir frontend para producción
frontend-build:
	@echo "Construyendo frontend para producción..."
	cd frontend && npm run build
	@echo "Frontend construido para producción"

# Limpiar archivos generados
clean:
	@echo "Limpiando archivos generados..."
	rm -rf out/
	rm -rf cache/
	rm -rf broadcast/
	rm -rf frontend/.next/
	rm -rf frontend/out/
	@echo "Limpieza completada"

# Comando completo: instalar, compilar, testear y desplegar
all: install build test deploy-local
	@echo "Proceso completo finalizado"

# Comando para desarrollo: instalar, compilar, testear y iniciar frontend
dev: install build test frontend-install
	@echo "Entorno de desarrollo listo"
	@echo "Ejecuta 'make frontend-dev' para iniciar el servidor de desarrollo"

# Verificar que las variables de entorno estén configuradas
check-env:
	@if [ -z "$(RPC_URL)" ]; then \
		echo "Error: RPC_URL no está configurado"; \
		exit 1; \
	fi
	@if [ -z "$(PRIVATE_KEY)" ]; then \
		echo "Error: PRIVATE_KEY no está configurado"; \
		exit 1; \
	fi
	@echo "Variables de entorno verificadas correctamente"

