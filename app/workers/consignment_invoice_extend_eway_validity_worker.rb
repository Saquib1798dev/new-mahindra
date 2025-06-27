class ConsignmentInvoiceExtendEwayValidityWorker
  include Sidekiq::Worker

  def perform(consignment_invoice_id)
    ci = ConsignmentInvoice.find_by(id: consignment_invoice_id)
    return unless ci

    ci.create_eway_record_for_extending_validity
  end
end
