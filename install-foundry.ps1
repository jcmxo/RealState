# Script de instalación de Foundry para Windows
# Ejecutar como administrador

Write-Host "🔧 Instalando Foundry en Windows..." -ForegroundColor Green

# Verificar si ya está instalado
if (Get-Command forge -ErrorAction SilentlyContinue) {
    Write-Host "✅ Foundry ya está instalado" -ForegroundColor Green
    forge --version
    exit 0
}

# Crear directorio temporal
$tempDir = "$env:TEMP\foundry-install"
if (Test-Path $tempDir) {
    Remove-Item $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

try {
    Write-Host "📥 Descargando instalador de Foundry..." -ForegroundColor Yellow
    
    # Descargar el instalador
    $installerUrl = "https://foundry.paradigm.xyz"
    $installerPath = "$tempDir\foundryup.exe"
    
    # Usar diferentes métodos de descarga
    try {
        Invoke-WebRequest -Uri $installerUrl -OutFile $installerPath -UseBasicParsing
    } catch {
        Write-Host "⚠️ Error con Invoke-WebRequest, intentando con curl..." -ForegroundColor Yellow
        # Intentar con curl real si está disponible
        if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
            & curl.exe -L $installerUrl -o $installerPath
        } else {
            throw "No se pudo descargar el instalador"
        }
    }
    
    if (Test-Path $installerPath) {
        Write-Host "✅ Instalador descargado correctamente" -ForegroundColor Green
        
        Write-Host "🚀 Ejecutando instalador..." -ForegroundColor Yellow
        & $installerPath
        
        Write-Host "⏳ Esperando instalación..." -ForegroundColor Yellow
        Start-Sleep -Seconds 5
        
        # Verificar instalación
        if (Get-Command forge -ErrorAction SilentlyContinue) {
            Write-Host "✅ Foundry instalado correctamente!" -ForegroundColor Green
            Write-Host "📋 Versión instalada:" -ForegroundColor Cyan
            forge --version
        } else {
            Write-Host "⚠️ Instalación completada, pero forge no está en PATH" -ForegroundColor Yellow
            Write-Host "💡 Intenta reiniciar PowerShell o agregar manualmente al PATH" -ForegroundColor Cyan
        }
    } else {
        throw "No se pudo descargar el instalador"
    }
    
} catch {
    Write-Host "❌ Error durante la instalación: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "💡 Alternativas:" -ForegroundColor Cyan
    Write-Host "   1. Descargar manualmente desde: https://foundry.paradigm.xyz" -ForegroundColor White
    Write-Host "   2. Usar WSL (Windows Subsystem for Linux)" -ForegroundColor White
    Write-Host "   3. Usar Git Bash con curl" -ForegroundColor White
} finally {
    # Limpiar archivos temporales
    if (Test-Path $tempDir) {
        Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "`n📚 Para más información: https://book.getfoundry.sh/getting-started/installation" -ForegroundColor Cyan
