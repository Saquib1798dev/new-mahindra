# app/workers/check_contracts_for_rate_worker.rb
class CheckContractsForRateWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform
    FuelCharge.check_contracts_for_rate
  end
end
