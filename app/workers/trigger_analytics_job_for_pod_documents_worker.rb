class TriggerAnalyticsJobForPodDocumentsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(attachable_id, attachable_class)
    attachable = attachable_class.constantize.find_by(id: attachable_id)
    return unless attachable

    attachable.trigger_analytics_job_for_pod_propagatable_documents
  end
end
