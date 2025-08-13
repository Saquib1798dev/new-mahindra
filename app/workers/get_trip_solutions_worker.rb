class GetTripSolutionsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  
  def perform(job_id, lane, manifest_date)
    job = TripJob.find_by(id: job_id)
    return unless job.present?
    job.get_trip_solutions(lane, manifest_date)

    Rails.logger.info("GetTripSolutionsWorker -- Completed")
  rescue => e
    Rails.logger.error("GetTripSolutionsWorker -- Error: #{e.message}")
    raise e
  end
end
