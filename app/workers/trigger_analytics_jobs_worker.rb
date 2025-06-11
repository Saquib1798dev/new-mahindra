class TriggerAnalyticsJobsWorker
  include Sidekiq::Worker

  def perform(manifest_id)
    manifest = Manifest.find_by(id: manifest_id)
    return unless manifest

    manifest.trigger_analytics_jobs_for_related_models
  end
end
