class RecomputeDistanceAndHoursForChallanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id)
    challan = Challan.find_by(id: challan_id)
    return unless challan

    challan.send(:recompute_distance_and_hours)
  end
end
