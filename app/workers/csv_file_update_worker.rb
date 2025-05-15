class CsvFileUpdateWorker
  include Sidekiq::Worker

  def perform(submit_json, doc_no_or_message, odn_no, b)
    SapInvoiceMaster.new.update_csv_file(submit_json, doc_no_or_message, odn_no, b)
  end
end