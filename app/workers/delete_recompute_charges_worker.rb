# app/workers/recompute_charges_worker.rb
class DeleteRecomputeChargesWorker
  include Sidekiq::Worker
  sidekiq_options queue: :delete_recompute_charges, retry: 5

  def perform(chargeable_class, chargeable_id)
    klass      = chargeable_class.constantize
    chargeable = klass.find(chargeable_id) # raises RecordNotFound if missing

    begin
      chargeable.delete_and_recompute_charges
    rescue ActiveRecord::Deadlocked => e
      Rails.logger.warn(
        "Deadlock detected in #{self.class} for #{chargeable_class}(id=#{chargeable_id}). " \
        "Retrying… #{e.class}: #{e.message}"
      )
      raise e # let Sidekiq catch and retry
    end
  end
end
