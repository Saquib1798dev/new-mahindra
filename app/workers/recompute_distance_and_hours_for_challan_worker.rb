class RecomputeDistanceAndHoursForChallanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id)
    begin
      challan = Challan.find(challan_id)
      challan.send(:recompute_distance_and_hours)
    rescue ActiveRecord::RecordNotFound
      logger.error("Challan with ID #{challan_id} not found")
    rescue StandardError => e
      logger.error("Error occurred while recomputing distance and hours for Challan #{challan_id}: #{e.message}")
    end
  end
end
