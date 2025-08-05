class UpdateAttachmentVerificationStatusWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(attachment_id, is_pdf)
    attachment = Attachment.find_by(id: attachment_id)
    return unless attachment

    attachment.update_verification_status(is_pdf)
  end
end
