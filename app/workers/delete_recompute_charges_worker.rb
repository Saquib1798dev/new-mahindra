# app/workers/recompute_charges_worker.rb
class DeleteRecomputeChargesWorker
  include Sidekiq::Worker

  def perform(chargeable_class, chargeable_id)
    klass = chargeable_class.constantize
    chargeable = klass.find_by(id: chargeable_id)
    chargeable&.delete_and_recompute_charges
  end
end
