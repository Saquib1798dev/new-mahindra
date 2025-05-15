class RecomputeDistanceForChallanWorker
  include Sidekiq::Worker

  def perform(challan_id)
    challan = Challan.find_by(id: challan_id)
    return unless challan

    challan.recompute_distance!
  end
end
