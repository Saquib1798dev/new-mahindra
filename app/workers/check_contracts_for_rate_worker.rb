# app/workers/check_contracts_for_rate_worker.rb
class CheckContractsForRateWorker
  include Sidekiq::Worker

  def perform
    FuelCharge.check_contracts_for_rate
  end
end
