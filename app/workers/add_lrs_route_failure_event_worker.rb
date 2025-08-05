class AddLrsRouteFailureEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lane_id, lane_class, unassigned_hash)
    lane = lane_class.constantize.find_by(id: lane_id)
    return unless lane

    Manifest.add_lrs_route_failure_event(lane, unassigned_hash)
  end
end
