import React, { useState, useEffect } from 'react';
import { ContractManager, ContractData, ContractState, parseTokenAmount, formatTokenAmount } from '../lib/ethers';
import toast from 'react-hot-toast';

interface PayRentFormProps {
  contractManager: ContractManager;
  contractData: ContractData;
  tokenInfo: { name: string; symbol: string; decimals: number };
  onTransactionComplete: () => void;
}

export const PayRentForm: React.FC<PayRentFormProps> = ({
  contractManager,
  contractData,
  tokenInfo,
  onTransactionComplete
}) => {
  const [selectedMonth, setSelectedMonth] = useState<number>(1);
  const [isLoading, setIsLoading] = useState(false);
  const [userBalance, setUserBalance] = useState<bigint>(0n);
  const [userAllowance, setUserAllowance] = useState<bigint>(0n);

  const { contractInfo, state, rentPaid } = contractData;

  // Obtener meses disponibles para pago
  const availableMonths = Array.from(
    { length: Number(contractInfo.rentalMonths) },
    (_, i) => i + 1
  ).filter(month => !rentPaid[month - 1]);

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

  const handlePayRent = async () => {
    if (!selectedMonth) {
      toast.error('Selecciona un mes para pagar');
      return;
    }

    setIsLoading(true);
    try {
      const amount = contractInfo.monthlyRent;
      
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

      // Pagar renta
      toast.loading('Procesando pago de renta...', { id: 'payRent' });
      const tx = await contractManager.payRent(selectedMonth, amount);
      await tx.wait();
      
      toast.success(`Renta del mes ${selectedMonth} pagada correctamente`, { id: 'payRent' });
      onTransactionComplete();
      
    } catch (error: any) {
      console.error('Error pagando renta:', error);
      toast.error(`Error: ${error.message || 'Error desconocido'}`, { id: 'payRent' });
    } finally {
      setIsLoading(false);
    }
  };

  const canPayRent = state === ContractState.Renting && 
                    availableMonths.length > 0 && 
                    userBalance >= contractInfo.monthlyRent;

  if (state !== ContractState.Renting) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Pagar Renta</h3>
        <p className="text-gray-600">
          El contrato no está en estado de alquiler. Estado actual: {state}
        </p>
      </div>
    );
  }

  if (availableMonths.length === 0) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Pagar Renta</h3>
        <p className="text-gray-600">
          Todas las rentas han sido pagadas.
        </p>
      </div>
    );
  }

  return (
    <div className="card">
      <h3 className="text-lg font-semibold text-gray-900 mb-4">Pagar Renta</h3>
      
      <div className="space-y-4">
        <div>
          <label className="label">Seleccionar Mes</label>
          <select
            value={selectedMonth}
            onChange={(e) => setSelectedMonth(Number(e.target.value))}
            className="input"
            disabled={isLoading}
          >
            {availableMonths.map(month => (
              <option key={month} value={month}>
                Mes {month}
              </option>
            ))}
          </select>
        </div>

        <div className="bg-gray-50 border border-gray-200 rounded-lg p-4">
          <h4 className="text-sm font-medium text-gray-700 mb-2">Detalles del Pago</h4>
          <div className="space-y-2">
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Mes:</span>
              <span className="text-sm font-medium">{selectedMonth}</span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Monto:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(contractInfo.monthlyRent, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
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

        {userBalance < contractInfo.monthlyRent && (
          <div className="bg-red-50 border border-red-200 rounded-lg p-4">
            <p className="text-sm text-red-700">
              Saldo insuficiente. Necesitas al menos {formatTokenAmount(contractInfo.monthlyRent, tokenInfo.decimals)} {tokenInfo.symbol}
            </p>
          </div>
        )}

        <button
          onClick={handlePayRent}
          disabled={!canPayRent || isLoading}
          className={`w-full ${canPayRent && !isLoading ? 'btn-primary' : 'btn-disabled'}`}
        >
          {isLoading ? 'Procesando...' : `Pagar Renta del Mes ${selectedMonth}`}
        </button>
      </div>
    </div>
  );
};

