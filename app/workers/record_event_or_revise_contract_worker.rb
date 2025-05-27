# app/workers/record_event_or_revise_contract_worker.rb
class RecordEventOrReviseContractWorker
  include Sidekiq::Worker

  def perform(contract_id)
    contract = Contract.find_by(id: contract_id)
    return unless contract

    FuelCharge.record_event_or_revise_contract(contract)
  end
end
