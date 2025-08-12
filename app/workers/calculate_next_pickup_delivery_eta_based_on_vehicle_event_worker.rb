class CalculateNextPickupDeliveryEtaBasedOnVehicleEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(event_id, first_pickup)
    event = Event.find_by(id: event_id)
    return unless event

    event.calculate_next_pickup_delivery_eta_based_on_vehicle_event(first_pickup)
  end
end
