class InvoicePdfWorker
    include Sidekiq::Worker
    sidekiq_options queue: 'invoicepdf'
    
  def perform(i_id, i_class)
    invoice = i_class.constantize.find_by(id: i_id)
    MnmObExtension.new.send_invoice_pdf(invoice)
  end 
end
  