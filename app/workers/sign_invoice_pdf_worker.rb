class SignInvoicePdfWorker
  include Sidekiq::Worker

  def perform(invoice_id, user_id, company_id)
    invoice = Invoice.find(invoice_id)
    user = User.find(user_id)
    
    invoice.sign_invoice_pdf(user, company_id)
  end
end
