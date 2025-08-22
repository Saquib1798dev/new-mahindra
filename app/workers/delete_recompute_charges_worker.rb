# app/workers/recompute_charges_worker.rb
class DeleteRecomputeChargesWorker
  include Sidekiq::Worker
  sidekiq_options queue: :'delete-recompute-charges', retry: 5

  def perform(chargeable_class, chargeable_id)
    klass      = chargeable_class.constantize
    chargeable = klass.find(chargeable_id)          # raises RecordNotFound if missing
    chargeable.delete_and_recompute_charges         # any exception here will bubble → retry
  end
end
