# app/workers/compute_rate_offline_worker.rb
class ComputeRateOfflineWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id)
    consignment = Lr.find_by(id: lr_id)
    consignment&.compute_rate_offline
  end
end
