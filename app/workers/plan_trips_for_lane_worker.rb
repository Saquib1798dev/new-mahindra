class PlanTripsForLaneWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(service_provider_id, service_provider_class, lane_id, truck_category_list, date, slot)
    service_provider = service_provider_class.constantize.find_by(id: service_provider_id)
    lane = Lane.find_by(id: lane_id)
    return unless service_provider && lane

    service_provider.plan_trips_for_lane(lane.id, truck_category_list, date, slot)
  end
end
