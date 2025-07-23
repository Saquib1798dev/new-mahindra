class MesplTripSendLrDetailsToMesplSftpWorker
  include Sidekiq::Worker

  sidekiq_options queue: :addnl

  def perform(record_id, record_class, task_hash, retry_count)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.send_lr_details_to_mespl_sftp(task_hash.with_indifferent_access, retry_count)
  end
end
