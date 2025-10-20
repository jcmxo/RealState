import React, { useState, useEffect } from 'react';
import { Toaster } from 'react-hot-toast';
import { ContractManager, ContractData, ContractState } from '../lib/ethers';
import { ContractStatusCard } from '../components/ContractStatusCard';
import { PayRentForm } from '../components/PayRentForm';
import { PayReserveForm } from '../components/PayReserveForm';
import { ActivateOptionForm } from '../components/ActivateOptionForm';
import { ExecutePurchaseForm } from '../components/ExecutePurchaseForm';
import toast from 'react-hot-toast';

// Configuración del contrato (se actualizará con el despliegue)
const CONTRACT_ADDRESS = process.env.NEXT_PUBLIC_CONTRACT_ADDRESS || '0x...';
const TOKEN_ADDRESS = process.env.NEXT_PUBLIC_TOKEN_ADDRESS || '0x...';

export default function Home() {
  const [contractManager, setContractManager] = useState<ContractManager | null>(null);
  const [contractData, setContractData] = useState<ContractData | null>(null);
  const [tokenInfo, setTokenInfo] = useState<{ name: string; symbol: string; decimals: number } | null>(null);
  const [userAddress, setUserAddress] = useState<string>('');
  const [isTenant, setIsTenant] = useState<boolean>(false);
  const [isOwner, setIsOwner] = useState<boolean>(false);
  const [isConnected, setIsConnected] = useState<boolean>(false);
  const [isLoading, setIsLoading] = useState<boolean>(false);

  // Inicializar contrato
  useEffect(() => {
    if (CONTRACT_ADDRESS && TOKEN_ADDRESS && CONTRACT_ADDRESS !== '0x...') {
      const manager = new ContractManager(CONTRACT_ADDRESS, TOKEN_ADDRESS);
      setContractManager(manager);
    }
  }, []);

  // Conectar a MetaMask
  const connectWallet = async () => {
    if (!contractManager) {
      toast.error('Contrato no configurado');
      return;
    }

    try {
      setIsLoading(true);
      await contractManager.connect();
      
      const [address, tokenInfo, tenant, owner] = await Promise.all([
        contractManager.getUserAddress(),
        contractManager.getTokenInfo(),
        contractManager.isTenant(),
        contractManager.isOwner()
      ]);

      setUserAddress(address);
      setTokenInfo(tokenInfo);
      setIsTenant(tenant);
      setIsOwner(owner);
      setIsConnected(true);

      toast.success('Wallet conectada correctamente');
      await loadContractData();
    } catch (error: any) {
      console.error('Error conectando wallet:', error);
      toast.error(`Error: ${error.message || 'Error desconocido'}`);
    } finally {
      setIsLoading(false);
    }
  };

  // Cargar datos del contrato
  const loadContractData = async () => {
    if (!contractManager) return;

    try {
      const data = await contractManager.getContractData();
      setContractData(data);
    } catch (error) {
      console.error('Error cargando datos del contrato:', error);
      toast.error('Error cargando datos del contrato');
    }
  };

  // Manejar transacciones completadas
  const handleTransactionComplete = async () => {
    await loadContractData();
  };

  // Verificar si MetaMask está instalado
  const isMetaMaskInstalled = typeof window !== 'undefined' && window.ethereum;

  if (!isMetaMaskInstalled) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center">
        <div className="max-w-md w-full bg-white rounded-lg shadow-md p-6 text-center">
          <h1 className="text-2xl font-bold text-gray-900 mb-4">
            MetaMask Requerido
          </h1>
          <p className="text-gray-600 mb-6">
            Para usar esta aplicación, necesitas instalar MetaMask.
          </p>
          <a
            href="https://metamask.io/"
            target="_blank"
            rel="noopener noreferrer"
            className="btn-primary"
          >
            Instalar MetaMask
          </a>
        </div>
      </div>
    );
  }

  if (!contractManager) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center">
        <div className="max-w-md w-full bg-white rounded-lg shadow-md p-6 text-center">
          <h1 className="text-2xl font-bold text-gray-900 mb-4">
            Configuración Requerida
          </h1>
          <p className="text-gray-600 mb-6">
            El contrato no está configurado. Asegúrate de desplegar el contrato primero.
          </p>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gray-50">
      <Toaster position="top-right" />
      
      {/* Header */}
      <header className="bg-white shadow-sm border-b border-gray-200">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex justify-between items-center py-4">
            <div>
              <h1 className="text-2xl font-bold text-gray-900">
                Alquiler con Opción de Compra
              </h1>
              <p className="text-sm text-gray-600">
                Aplicación Web3 para gestión de alquiler con opción de compra
              </p>
            </div>
            
            <div className="flex items-center space-x-4">
              {isConnected ? (
                <div className="flex items-center space-x-2">
                  <div className="w-2 h-2 bg-green-500 rounded-full"></div>
                  <span className="text-sm text-gray-600">
                    {userAddress.slice(0, 6)}...{userAddress.slice(-4)}
                  </span>
                  <span className="text-xs text-gray-500">
                    {isOwner ? 'Propietario' : isTenant ? 'Inquilino' : 'Visitante'}
                  </span>
                </div>
              ) : (
                <button
                  onClick={connectWallet}
                  disabled={isLoading}
                  className={`${!isLoading ? 'btn-primary' : 'btn-disabled'}`}
                >
                  {isLoading ? 'Conectando...' : 'Conectar Wallet'}
                </button>
              )}
            </div>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {!isConnected ? (
          <div className="text-center py-12">
            <h2 className="text-xl font-semibold text-gray-900 mb-4">
              Conecta tu Wallet
            </h2>
            <p className="text-gray-600 mb-6">
              Conecta tu wallet de MetaMask para interactuar con el contrato.
            </p>
            <button
              onClick={connectWallet}
              disabled={isLoading}
              className={`${!isLoading ? 'btn-primary' : 'btn-disabled'}`}
            >
              {isLoading ? 'Conectando...' : 'Conectar MetaMask'}
            </button>
          </div>
        ) : !contractData ? (
          <div className="text-center py-12">
            <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary-600 mx-auto"></div>
            <p className="text-gray-600 mt-4">Cargando datos del contrato...</p>
          </div>
        ) : (
          <div className="space-y-8">
            {/* Estado del Contrato */}
            <ContractStatusCard
              contractData={contractData}
              tokenInfo={tokenInfo!}
              userAddress={userAddress}
              isTenant={isTenant}
              isOwner={isOwner}
            />

            {/* Formularios de Acción */}
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
              {/* Pagar Renta */}
              <PayRentForm
                contractManager={contractManager}
                contractData={contractData}
                tokenInfo={tokenInfo!}
                onTransactionComplete={handleTransactionComplete}
              />

              {/* Pagar Reserva */}
              <PayReserveForm
                contractManager={contractManager}
                contractData={contractData}
                tokenInfo={tokenInfo!}
                onTransactionComplete={handleTransactionComplete}
              />

              {/* Activar Opción */}
              <ActivateOptionForm
                contractManager={contractManager}
                contractData={contractData}
                onTransactionComplete={handleTransactionComplete}
              />

              {/* Ejecutar Compra */}
              <ExecutePurchaseForm
                contractManager={contractManager}
                contractData={contractData}
                tokenInfo={tokenInfo!}
                onTransactionComplete={handleTransactionComplete}
              />
            </div>

            {/* Información Adicional */}
            <div className="bg-white rounded-lg shadow-md p-6">
              <h3 className="text-lg font-semibold text-gray-900 mb-4">
                Información del Contrato
              </h3>
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
                <div>
                  <span className="text-gray-600">Dirección del Contrato:</span>
                  <span className="font-mono ml-2">{CONTRACT_ADDRESS}</span>
                </div>
                <div>
                  <span className="text-gray-600">Dirección del Token:</span>
                  <span className="font-mono ml-2">{TOKEN_ADDRESS}</span>
                </div>
                <div>
                  <span className="text-gray-600">Token:</span>
                  <span className="ml-2">{tokenInfo?.name} ({tokenInfo?.symbol})</span>
                </div>
                <div>
                  <span className="text-gray-600">Decimales:</span>
                  <span className="ml-2">{tokenInfo?.decimals}</span>
                </div>
              </div>
            </div>
          </div>
        )}
      </main>

      {/* Footer */}
      <footer className="bg-white border-t border-gray-200 mt-12">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-6">
          <div className="text-center text-sm text-gray-600">
            <p>
              Aplicación Web3 de Alquiler con Opción de Compra - 
              Desarrollado con Solidity, Next.js y ethers.js
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}

