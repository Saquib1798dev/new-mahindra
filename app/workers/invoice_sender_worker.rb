# app/workers/invoice_sender_worker.rb
class InvoiceSenderWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'generate-invoice'

  def perform(event_id, retry_count)
    event = Event.find(event_id) # You can customize how you fetch the event
    # Assuming this method exists somewhere
    MnmObExtension.new.send_invoice_on_submit(event, retry_count)
  end
end
