# app/workers/send_email_to_users_worker.rb
class SendEmailToUsersWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # Change to :notifications or custom queue if needed

  def perform(record_class, record_id)
    Rails.logger.info("▶ SendEmailToUsersWorker started for #{record_class}(#{record_id})")

    record = record_class.constantize.find_by(id: record_id)
    if record
      record.send_email_to_users
      Rails.logger.info("✅ Email sent via SendEmailToUsersWorker for #{record_class}(#{record_id})")
    else
      Rails.logger.warn("⚠ SendEmailToUsersWorker: #{record_class}(#{record_id}) not found")
    end
  end
end
