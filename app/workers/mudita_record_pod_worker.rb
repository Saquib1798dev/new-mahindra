class MuditaRecordPodWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, final_pod_data, curr_user_id)
    lr = Lr.find_by(id: lr_id)
    return unless lr

    integration = MuditaTrackingIntegration.new
    integration.record_pod(lr, final_pod_data, curr_user_id)
  end
end
