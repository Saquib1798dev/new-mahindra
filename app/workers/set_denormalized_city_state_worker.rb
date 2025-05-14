class SetDenormalizedCityStateWorker
  include Sidekiq::Worker

  def perform(lane_id)
    lane = Lane.find_by(id: lane_id)
    return unless lane

    lane.set_denormalized_city_state!
  end
end
