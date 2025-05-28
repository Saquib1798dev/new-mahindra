class CygnetInvoiceMasterGetStatusWorker
  include Sidekiq::Worker

  def perform(invoice_id, reference)
    invoice = Invoice.find_by(id: invoice_id)
    return unless invoice

    CygnetInvoiceMaster.get_status(invoice, reference)
  end
end
