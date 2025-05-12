class ConsignmentInvoiceNotificationWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(ci_id, event_type)
    ci = ConsignmentInvoice.find_by(id: ci_id)
    return unless ci

    DmsIntegration.new.notify_ci(ci, event_type)
  end
end
