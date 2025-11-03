class UpdateAttachmentVerificationStatusWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(attachment_id, is_pdf)
    attachment = Attachment.find(attachment_id)
    attachment.update_verification_status(is_pdf)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "UpdateAttachmentVerificationStatusWorker: Not found ID=#{attachment_id} (#{e.class}: #{e.message})"
    raise
  end
end
