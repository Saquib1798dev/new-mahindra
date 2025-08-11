class RecomputeAttachedVehicleWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'


  def perform(vehicle_class, vehicle_id, starts_at, ends_at, type)
    vehicle = vehicle_class.constantize.find_by(id: vehicle_id)
    return unless vehicle

    vehicle.recompute(starts_at, ends_at, type)
  end
end
