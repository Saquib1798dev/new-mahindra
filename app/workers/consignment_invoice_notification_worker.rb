class ConsignmentInvoiceNotificationWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default, retry: 5     # same reliability as DelayedJob

  # Only IDs cross the wire → no serialization errors
  def perform(ci_id, event_id)
    # ── 1. Re-load the models ──────────────────────────────
    event = Event.find_by(id: event_id)
    return unless event                                        # job becomes a no-op if data deleted

    lr    = event.eventable
    return unless lr                                           # safety

    ci    = ConsignmentInvoice.find_by(id: ci_id)
    return unless ci                                           # safety

    # ── 2. Build a fresh DmsIntegration with the same ivars ─
    integration = DmsIntegration.new
   integration.lr = lr
   integration.event = event
    # ── 3. Delegate to the original logic ───────────────────
    integration.notify_ci(ci, event.event_type)
  end
end

