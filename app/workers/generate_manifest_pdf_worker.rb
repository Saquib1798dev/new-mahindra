# app/workers/generate_manifest_pdf_worker.rb
class GenerateManifestPdfWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'custom_mail'

  def perform(manifest_id, email_ids, company_id, user_id, file_type, attachment_as_link)
    manifest = Manifest.find_by(id: manifest_id)
    company = Company.find_by(id: company_id)
    user = User.find_by(id: user_id)

    return unless manifest && company && user

    email_ids = [email_ids].flatten

    manifest.generate_pdf_and_send_email(
      email_ids,
      company,
      user,
      file_type,
      attachment_as_link
    )
  end
end
