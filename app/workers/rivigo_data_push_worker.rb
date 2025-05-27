class RivigoDataPushWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(file_path, file_name, lr_ids, remote_path = "")
    RivigoIntegration.data_push(file_path, file_name, lr_ids, remote_path)
  end
end
