import React, { useState, useEffect } from 'react';
import { ContractManager, ContractData, ContractState, formatTokenAmount } from '../lib/ethers';
import toast from 'react-hot-toast';

interface ExecutePurchaseFormProps {
  contractManager: ContractManager;
  contractData: ContractData;
  tokenInfo: { name: string; symbol: string; decimals: number };
  onTransactionComplete: () => void;
}

export const ExecutePurchaseForm: React.FC<ExecutePurchaseFormProps> = ({
  contractManager,
  contractData,
  tokenInfo,
  onTransactionComplete
}) => {
  const [isLoading, setIsLoading] = useState(false);
  const [userBalance, setUserBalance] = useState<bigint>(0n);
  const [userAllowance, setUserAllowance] = useState<bigint>(0n);

  const { contractInfo, state, purchaseAmount } = contractData;

  // Cargar balance y allowance del usuario
  useEffect(() => {
    const loadUserData = async () => {
      try {
        const [balance, allowance] = await Promise.all([
          contractManager.getUserBalance(),
          contractManager.getUserAllowance()
        ]);
        setUserBalance(balance);
        setUserAllowance(allowance);
      } catch (error) {
        console.error('Error cargando datos del usuario:', error);
      }
    };

    loadUserData();
  }, [contractManager]);

  const handleExecutePurchase = async () => {
    setIsLoading(true);
    try {
      // Verificar si necesita aprobar tokens
      if (userAllowance < purchaseAmount) {
        toast.loading('Aprobando tokens...', { id: 'approve' });
        const approveTx = await contractManager.approveTokens(purchaseAmount);
        await approveTx.wait();
        toast.success('Tokens aprobados correctamente', { id: 'approve' });
        
        // Actualizar allowance
        const newAllowance = await contractManager.getUserAllowance();
        setUserAllowance(newAllowance);
      }

      // Ejecutar compra
      toast.loading('Ejecutando compra...', { id: 'executePurchase' });
      const tx = await contractManager.executePurchase(purchaseAmount);
      await tx.wait();
      
      toast.success('¡Compra ejecutada correctamente! ¡Felicitaciones!', { id: 'executePurchase' });
      onTransactionComplete();
      
    } catch (error: any) {
      console.error('Error ejecutando compra:', error);
      toast.error(`Error: ${error.message || 'Error desconocido'}`, { id: 'executePurchase' });
    } finally {
      setIsLoading(false);
    }
  };

  const canExecutePurchase = state === ContractState.OptionActive && 
                            userBalance >= purchaseAmount;

  if (state !== ContractState.OptionActive) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Ejecutar Compra</h3>
        <p className="text-gray-600">
          El contrato no está en estado de opción activa. Estado actual: {state}
        </p>
      </div>
    );
  }

  return (
    <div className="card">
      <h3 className="text-lg font-semibold text-gray-900 mb-4">Ejecutar Compra</h3>
      
      <div className="space-y-4">
        <div className="bg-green-50 border border-green-200 rounded-lg p-4">
          <h4 className="text-sm font-medium text-green-800 mb-2">🎉 ¡Opción de Compra Activa!</h4>
          <p className="text-sm text-green-700 mb-2">
            Tienes la opción de comprar la propiedad. Ejecuta la compra antes de la fecha de expiración.
          </p>
          <div className="space-y-1">
            <div className="flex justify-between">
              <span className="text-sm text-green-600">Fecha de Expiración:</span>
              <span className="text-sm font-medium text-green-800">
                {new Date(Number(contractInfo.optionExpireDate) * 1000).toLocaleDateString('es-ES')}
              </span>
            </div>
          </div>
        </div>

        <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
          <h4 className="text-sm font-medium text-blue-800 mb-2">Detalles de la Compra</h4>
          <div className="space-y-2">
            <div className="flex justify-between">
              <span className="text-sm text-blue-600">Precio Total:</span>
              <span className="text-sm font-medium text-blue-800">
                {formatTokenAmount(contractInfo.purchasePrice, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-blue-600">Reserva Aplicada:</span>
              <span className="text-sm font-medium text-blue-800">
                {contractInfo.reserveRefundable ? '0' : formatTokenAmount(contractInfo.reserveAmount, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between border-t border-blue-200 pt-2">
              <span className="text-sm font-semibold text-blue-800">Monto a Pagar:</span>
              <span className="text-sm font-bold text-blue-900">
                {formatTokenAmount(purchaseAmount, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
          </div>
        </div>

        <div className="bg-gray-50 border border-gray-200 rounded-lg p-4">
          <h4 className="text-sm font-medium text-gray-700 mb-2">Tu Información</h4>
          <div className="space-y-2">
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Tu Balance:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(userBalance, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Allowance:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(userAllowance, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
          </div>
        </div>

        {contractInfo.reserveRefundable ? (
          <div className="bg-green-50 border border-green-200 rounded-lg p-4">
            <p className="text-sm text-green-700">
              💡 Como tu reserva es reembolsable, debes pagar el precio completo de la propiedad.
            </p>
          </div>
        ) : (
          <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
            <p className="text-sm text-blue-700">
              💡 Tu reserva se descuenta del precio total, por lo que solo pagas {formatTokenAmount(purchaseAmount, tokenInfo.decimals)} {tokenInfo.symbol}.
            </p>
          </div>
        )}

        {userBalance < purchaseAmount && (
          <div className="bg-red-50 border border-red-200 rounded-lg p-4">
            <p className="text-sm text-red-700">
              Saldo insuficiente. Necesitas al menos {formatTokenAmount(purchaseAmount, tokenInfo.decimals)} {tokenInfo.symbol}
            </p>
          </div>
        )}

        <button
          onClick={handleExecutePurchase}
          disabled={!canExecutePurchase || isLoading}
          className={`w-full ${canExecutePurchase && !isLoading ? 'btn-success' : 'btn-disabled'}`}
        >
          {isLoading ? 'Procesando...' : `Ejecutar Compra - ${formatTokenAmount(purchaseAmount, tokenInfo.decimals)} ${tokenInfo.symbol}`}
        </button>
      </div>
    </div>
  );
};

