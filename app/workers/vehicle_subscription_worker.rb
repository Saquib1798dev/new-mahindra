class VehicleSubscriptionWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'default'
  
    def perform(vehicle_id, service_provider_id, service_receiver_id)
      vehicle = Vehicle.find_by(id: vehicle_id)
      if vehicle.present?
        vehicle.vehicle_subscription([service_provider_id, service_receiver_id])
      else
        Rails.logger.warn "VehicleSubscriptionWorker: Vehicle with ID #{vehicle_id} not found."
      end
    end
  end