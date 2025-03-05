class ComputeRateAndSaveWorker
    include Sidekiq::Worker
  
    def perform(chargeable_type, chargeable_id)
      chargeable_class = chargeable_type.constantize rescue nil
      if chargeable_class && chargeable_class.respond_to?(:find)
        chargeable = chargeable_class.find_by(id: chargeable_id)
        if chargeable
          chargeable.compute_rate_and_save
        else
          Rails.logger.warn "DeleteAndRecomputeChargesWorker: Chargeable with ID #{chargeable_id} not found for type #{chargeable_type}."
        end
      else
        Rails.logger.warn "DeleteAndRecomputeChargesWorker: Invalid chargeable type #{chargeable_type}."
      end
    end
  end