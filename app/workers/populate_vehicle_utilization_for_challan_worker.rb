class PopulateVehicleUtilizationForChallanWorker
  include Sidekiq::Worker

  def perform(challan_id)
    challan = Challan.find_by(id: challan_id)
    return unless challan

    challan.populate_vehicle_utilization!
  end
end
