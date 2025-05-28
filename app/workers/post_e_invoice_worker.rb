class PostEInvoiceWorker
  include Sidekiq::Worker

  def perform(invoice_id)
    invoice = Invoice.find_by(id: invoice_id)
    return unless invoice

    invoice.post_e_invoice
  end
end
