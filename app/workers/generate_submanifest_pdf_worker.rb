class GenerateSubmanifestPdfWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'custom_mail'

  def perform(email_ids, company_id, user_id, submanifest_id)
    company = Company.find(company_id)
    user = User.find(user_id)
    submanifest = Submanifest.find(submanifest_id)

    submanifest.generate_pdf_and_send_email(email_ids, company, user)
  end
end
