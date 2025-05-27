class ChallanManageProvisionOfflineWorker
  include Sidekiq::Worker

  sidekiq_options queue: :provision

  def perform(record_id, record_class)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.manage_provision_offline
  end
end
