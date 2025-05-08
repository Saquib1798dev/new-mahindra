class ReminderToServiceProviderWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(rfp_header_id, to, message)
    rfp_header = ProposalRequestHeader.find(rfp_header_id)
    QuoteMailer.reminder_to_service_provider(rfp_header, to, message).deliver_now
  end
end