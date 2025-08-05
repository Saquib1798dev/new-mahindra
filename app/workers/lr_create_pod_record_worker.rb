class LrCreatePodRecordWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, is_pod_copy_received, current_user_id, delivered_at)
    lr = Lr.find_by(id: lr_id)
    return unless lr

    lr.create_pod_record(is_pod_copy_received, current_user_id, delivered_at)
  end
end
