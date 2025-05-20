class GetFileAndUpdateTripWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'load_planner'

  def perform(lane_id, file_name, retry_count)
    lane = Lane.find_by(id: lane_id)
    return unless lane

    lane.get_file_and_update_trip(file_name, retry_count)
  end
end
