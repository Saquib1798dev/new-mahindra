class TriggerAnalyticsJobsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id)
    manifest = Manifest.find(manifest_id)
    manifest.trigger_analytics_jobs_for_related_models
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "TriggerAnalyticsJobsWorker: Record not found for ID: #{manifest_id}"
    raise
  end
end
