class CsvFileUpdateWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  def perform(submit_json, doc_no_or_message, odn_no, b, invoice_id)
    invoice = Invoice.find(invoice_id)
    sap = SapInvoiceMaster.new
    sap.invoice = invoice
    sap.update_csv_file(submit_json, doc_no_or_message, odn_no, b)
  rescue ActiveRecord::RecordNotFound
    Rails.logger.error "CsvFileUpdateWorker not_found invoice_id=#{invoice_id}"
  end
end