import React, { useState, useEffect } from 'react';
import { ContractManager, ContractData, ContractState, formatTokenAmount } from '../lib/ethers';
import toast from 'react-hot-toast';

interface PayReserveFormProps {
  contractManager: ContractManager;
  contractData: ContractData;
  tokenInfo: { name: string; symbol: string; decimals: number };
  onTransactionComplete: () => void;
}

export const PayReserveForm: React.FC<PayReserveFormProps> = ({
  contractManager,
  contractData,
  tokenInfo,
  onTransactionComplete
}) => {
  const [isLoading, setIsLoading] = useState(false);
  const [userBalance, setUserBalance] = useState<bigint>(0n);
  const [userAllowance, setUserAllowance] = useState<bigint>(0n);

  const { contractInfo, state, reservePaid, lastMonthRentPaid } = contractData;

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

  const handlePayReserve = async () => {
    setIsLoading(true);
    try {
      const amount = contractInfo.reserveAmount;
      
      // Verificar si necesita aprobar tokens
      if (userAllowance < amount) {
        toast.loading('Aprobando tokens...', { id: 'approve' });
        const approveTx = await contractManager.approveTokens(amount);
        await approveTx.wait();
        toast.success('Tokens aprobados correctamente', { id: 'approve' });
        
        // Actualizar allowance
        const newAllowance = await contractManager.getUserAllowance();
        setUserAllowance(newAllowance);
      }

      // Pagar reserva
      toast.loading('Procesando pago de reserva...', { id: 'payReserve' });
      const tx = await contractManager.payReserve();
      await tx.wait();
      
      toast.success('Reserva pagada correctamente', { id: 'payReserve' });
      onTransactionComplete();
      
    } catch (error: any) {
      console.error('Error pagando reserva:', error);
      toast.error(`Error: ${error.message || 'Error desconocido'}`, { id: 'payReserve' });
    } finally {
      setIsLoading(false);
    }
  };

  const canPayReserve = state === ContractState.OptionEligible && 
                       !reservePaid && 
                       lastMonthRentPaid && 
                       userBalance >= contractInfo.reserveAmount;

  if (state !== ContractState.OptionEligible) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Pagar Reserva</h3>
        <p className="text-gray-600">
          El contrato no está en estado elegible para opción. Estado actual: {state}
        </p>
      </div>
    );
  }

  if (reservePaid) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Pagar Reserva</h3>
        <div className="bg-green-50 border border-green-200 rounded-lg p-4">
          <p className="text-green-700">
            ✅ La reserva ya ha sido pagada.
          </p>
        </div>
      </div>
    );
  }

  if (!lastMonthRentPaid) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Pagar Reserva</h3>
        <div className="bg-yellow-50 border border-yellow-200 rounded-lg p-4">
          <p className="text-yellow-700">
            ⚠️ Debes pagar la renta del último mes antes de poder pagar la reserva.
          </p>
        </div>
      </div>
    );
  }

  return (
    <div className="card">
      <h3 className="text-lg font-semibold text-gray-900 mb-4">Pagar Reserva</h3>
      
      <div className="space-y-4">
        <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
          <h4 className="text-sm font-medium text-blue-800 mb-2">Información de la Reserva</h4>
          <p className="text-sm text-blue-700 mb-2">
            Al pagar la reserva, activarás tu opción de compra de la propiedad.
          </p>
          <div className="space-y-1">
            <div className="flex justify-between">
              <span className="text-sm text-blue-600">Monto de Reserva:</span>
              <span className="text-sm font-medium text-blue-800">
                {formatTokenAmount(contractInfo.reserveAmount, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-blue-600">Fecha Límite:</span>
              <span className="text-sm font-medium text-blue-800">
                {new Date(Number(contractInfo.lastMonthDueDate) * 1000).toLocaleDateString('es-ES')}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-blue-600">Reembolsable:</span>
              <span className="text-sm font-medium text-blue-800">
                {contractInfo.reserveRefundable ? 'Sí' : 'No'}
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
              💡 Esta reserva es reembolsable. Si no ejecutas la compra a tiempo, podrás recuperar tu dinero.
            </p>
          </div>
        ) : (
          <div className="bg-orange-50 border border-orange-200 rounded-lg p-4">
            <p className="text-sm text-orange-700">
              ⚠️ Esta reserva NO es reembolsable. Si no ejecutas la compra a tiempo, perderás este dinero.
            </p>
          </div>
        )}

        {userBalance < contractInfo.reserveAmount && (
          <div className="bg-red-50 border border-red-200 rounded-lg p-4">
            <p className="text-sm text-red-700">
              Saldo insuficiente. Necesitas al menos {formatTokenAmount(contractInfo.reserveAmount, tokenInfo.decimals)} {tokenInfo.symbol}
            </p>
          </div>
        )}

        <button
          onClick={handlePayReserve}
          disabled={!canPayReserve || isLoading}
          className={`w-full ${canPayReserve && !isLoading ? 'btn-warning' : 'btn-disabled'}`}
        >
          {isLoading ? 'Procesando...' : 'Pagar Reserva'}
        </button>
      </div>
    </div>
  );
};

