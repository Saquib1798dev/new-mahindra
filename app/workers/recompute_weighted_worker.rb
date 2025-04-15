class RecomputeWeightedWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'default'
  
     def perform(challan_id)
      challan = Challan.find_by(id: challan_id)
      if challan
        challan.recompute_weight_based_on_lrs
      else
        Rails.logger.error "RecomputeWeightedWorker: Failed to find Challan with ID: #{challan_id}"
      end
    rescue StandardError => e
      Rails.logger.error "RecomputeWeightedWorker: Error - #{e.message}"
    end
end