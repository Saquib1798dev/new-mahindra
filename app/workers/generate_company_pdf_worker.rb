# app/workers/generate_company_pdf_worker.rb
class GenerateCompanyPdfWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'custom_mail'

  def perform(company_id, user_id, email_ids, file_type, attachment_as_link, lr_numbers)
    company = Company.find_by(id: company_id)
    user = User.find_by(id: user_id)
    return unless company && user

    email_ids = [email_ids].flatten

    company.send_later(
      :generate_pdf_and_send_email,
      email_ids,
      company,
      user,
      file_type,
      attachment_as_link,
      lr_numbers
    )
  end
end
