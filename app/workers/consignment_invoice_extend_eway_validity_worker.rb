class ConsignmentInvoiceExtendEwayValidityWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'cygnet'

  def perform(consignment_invoice_id)
    ci = ConsignmentInvoice.find(consignment_invoice_id)
    ci.create_eway_record_for_extending_validity
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error("ConsignmentInvoice not found: #{e.message}")
    raise e
  end
end
