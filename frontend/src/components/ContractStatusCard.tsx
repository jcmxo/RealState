import React from 'react';
import { ContractData, ContractState, getStateText, getStateClass, formatTokenAmount, formatDate } from '../lib/ethers';

interface ContractStatusCardProps {
  contractData: ContractData;
  tokenInfo: { name: string; symbol: string; decimals: number };
  userAddress: string;
  isTenant: boolean;
  isOwner: boolean;
}

export const ContractStatusCard: React.FC<ContractStatusCardProps> = ({
  contractData,
  tokenInfo,
  userAddress,
  isTenant,
  isOwner
}) => {
  const { contractInfo, state, balance, purchaseAmount, canActivateOption } = contractData;

  return (
    <div className="card">
      <div className="flex items-center justify-between mb-4">
        <h2 className="text-xl font-semibold text-gray-900">Estado del Contrato</h2>
        <span className={getStateClass(state)}>
          {getStateText(state)}
        </span>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mb-6">
        <div>
          <h3 className="text-sm font-medium text-gray-500 mb-2">Información General</h3>
          <div className="space-y-2">
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Renta Mensual:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(contractInfo.monthlyRent, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Meses de Alquiler:</span>
              <span className="text-sm font-medium">{contractInfo.rentalMonths.toString()}</span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Monto de Reserva:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(contractInfo.reserveAmount, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Precio de Compra:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(contractInfo.purchasePrice, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
          </div>
        </div>

        <div>
          <h3 className="text-sm font-medium text-gray-500 mb-2">Fechas Importantes</h3>
          <div className="space-y-2">
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Límite Reserva:</span>
              <span className="text-sm font-medium">
                {formatDate(contractInfo.lastMonthDueDate)}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Expira Opción:</span>
              <span className="text-sm font-medium">
                {formatDate(contractInfo.optionExpireDate)}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Reserva Reembolsable:</span>
              <span className="text-sm font-medium">
                {contractInfo.reserveRefundable ? 'Sí' : 'No'}
              </span>
            </div>
          </div>
        </div>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mb-6">
        <div>
          <h3 className="text-sm font-medium text-gray-500 mb-2">Estado de Pagos</h3>
          <div className="space-y-2">
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Rentas Pagadas:</span>
              <span className="text-sm font-medium">
                {contractData.rentPaid.filter(paid => paid).length} / {contractInfo.rentalMonths.toString()}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Reserva Pagada:</span>
              <span className="text-sm font-medium">
                {contractData.reservePaid ? 'Sí' : 'No'}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Último Mes Pagado:</span>
              <span className="text-sm font-medium">
                {contractData.lastMonthRentPaid ? 'Sí' : 'No'}
              </span>
            </div>
          </div>
        </div>

        <div>
          <h3 className="text-sm font-medium text-gray-500 mb-2">Balances</h3>
          <div className="space-y-2">
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Balance del Contrato:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(balance, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Rentas Recolectadas:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(contractData.totalRentCollected, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Reservas Recolectadas:</span>
              <span className="text-sm font-medium">
                {formatTokenAmount(contractData.reserveCollected, tokenInfo.decimals)} {tokenInfo.symbol}
              </span>
            </div>
          </div>
        </div>
      </div>

      {state === ContractState.OptionActive && (
        <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 mb-4">
          <h3 className="text-sm font-medium text-blue-800 mb-2">Información de Compra</h3>
          <div className="flex justify-between">
            <span className="text-sm text-blue-700">Monto a Pagar:</span>
            <span className="text-sm font-medium text-blue-800">
              {formatTokenAmount(purchaseAmount, tokenInfo.decimals)} {tokenInfo.symbol}
            </span>
          </div>
        </div>
      )}

      <div className="bg-gray-50 border border-gray-200 rounded-lg p-4">
        <h3 className="text-sm font-medium text-gray-700 mb-2">Información del Usuario</h3>
        <div className="space-y-2">
          <div className="flex justify-between">
            <span className="text-sm text-gray-600">Tu Dirección:</span>
            <span className="text-sm font-mono text-gray-800">
              {userAddress.slice(0, 6)}...{userAddress.slice(-4)}
            </span>
          </div>
          <div className="flex justify-between">
            <span className="text-sm text-gray-600">Rol:</span>
            <span className="text-sm font-medium">
              {isOwner ? 'Propietario' : isTenant ? 'Inquilino' : 'Visitante'}
            </span>
          </div>
          {state === ContractState.OptionEligible && canActivateOption && (
            <div className="flex justify-between">
              <span className="text-sm text-gray-600">Puede Activar Opción:</span>
              <span className="text-sm font-medium text-green-600">Sí</span>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

