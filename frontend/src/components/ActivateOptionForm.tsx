import React, { useState } from 'react';
import { ContractManager, ContractData, ContractState } from '../lib/ethers';
import toast from 'react-hot-toast';

interface ActivateOptionFormProps {
  contractManager: ContractManager;
  contractData: ContractData;
  onTransactionComplete: () => void;
}

export const ActivateOptionForm: React.FC<ActivateOptionFormProps> = ({
  contractManager,
  contractData,
  onTransactionComplete
}) => {
  const [isLoading, setIsLoading] = useState(false);

  const { state, canActivateOption } = contractData;

  const handleActivateOption = async () => {
    setIsLoading(true);
    try {
      toast.loading('Activando opción de compra...', { id: 'activateOption' });
      const tx = await contractManager.activateOption();
      await tx.wait();
      
      toast.success('¡Opción de compra activada correctamente!', { id: 'activateOption' });
      onTransactionComplete();
      
    } catch (error: any) {
      console.error('Error activando opción:', error);
      toast.error(`Error: ${error.message || 'Error desconocido'}`, { id: 'activateOption' });
    } finally {
      setIsLoading(false);
    }
  };

  if (state !== ContractState.OptionEligible) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Activar Opción</h3>
        <p className="text-gray-600">
          El contrato no está en estado elegible para opción. Estado actual: {state}
        </p>
      </div>
    );
  }

  if (!canActivateOption) {
    return (
      <div className="card">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Activar Opción</h3>
        <div className="bg-yellow-50 border border-yellow-200 rounded-lg p-4">
          <p className="text-yellow-700">
            ⚠️ No puedes activar la opción en este momento. Asegúrate de haber pagado:
          </p>
          <ul className="text-sm text-yellow-600 mt-2 list-disc list-inside">
            <li>La renta del último mes</li>
            <li>La reserva</li>
            <li>Estar dentro del plazo límite</li>
          </ul>
        </div>
      </div>
    );
  }

  return (
    <div className="card">
      <h3 className="text-lg font-semibold text-gray-900 mb-4">Activar Opción de Compra</h3>
      
      <div className="space-y-4">
        <div className="bg-green-50 border border-green-200 rounded-lg p-4">
          <h4 className="text-sm font-medium text-green-800 mb-2">✅ Condiciones Cumplidas</h4>
          <p className="text-sm text-green-700 mb-2">
            Has cumplido con todos los requisitos para activar tu opción de compra:
          </p>
          <ul className="text-sm text-green-600 list-disc list-inside">
            <li>✅ Renta del último mes pagada</li>
            <li>✅ Reserva pagada</li>
            <li>✅ Dentro del plazo límite</li>
          </ul>
        </div>

        <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
          <h4 className="text-sm font-medium text-blue-800 mb-2">¿Qué sucede al activar?</h4>
          <p className="text-sm text-blue-700">
            Al activar la opción, tendrás un período limitado para ejecutar la compra de la propiedad.
            Una vez activada, podrás proceder con la compra pagando el monto restante.
          </p>
        </div>

        <button
          onClick={handleActivateOption}
          disabled={isLoading}
          className={`w-full ${!isLoading ? 'btn-success' : 'btn-disabled'}`}
        >
          {isLoading ? 'Activando...' : 'Activar Opción de Compra'}
        </button>
      </div>
    </div>
  );
};
