class SignInvoicePdfWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(invoice_id, user_id, company_id)
    invoice = Invoice.find_by_id(invoice_id)
    user = User.find_by_id(user_id)
    return unless invoice && user
    invoice.sign_invoice_pdf(user, company_id)
  end
end
