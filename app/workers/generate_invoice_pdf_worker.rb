# app/workers/generate_invoice_pdf_worker.rb
class GenerateInvoicePdfWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'custom_mail'

  def perform(invoice_id, email_ids, company_id, user_id, include_pod_zip_in_email)
    invoice = Invoice.find_by(id: invoice_id)
    company = Company.find_by(id: company_id)
    user = User.find_by(id: user_id)

    return unless invoice && company && user

    invoice.generate_pdf_and_send_email(
      email_ids,
      company,
      user,
      include_pod_zip_in_email
    )
  end
end
