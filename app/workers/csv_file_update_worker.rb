class CsvFileUpdateWorker
  include Sidekiq::Worker
  def perform(submit_json, doc_no_or_message, odn_no, b, invoice_id)
    invoice = Invoice.find_by_id(invoice_id)
    return unless invoice

    sap = SapInvoiceMaster.new
    sap.invoice = invoice
    sap.update_csv_file(submit_json, doc_no_or_message, odn_no, b)
  end
end