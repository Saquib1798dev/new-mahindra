class GoogleApiTripDistanceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, update_flag = true, retry_flag = false)
    manifest = Manifest.find_by(id: record_id)
    return unless manifest

    manifest.google_api_trip_distance(update_flag, retry_flag)
  end
end
