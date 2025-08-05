class DeliverMessageFromNotifierWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(notifier_id, facility_ids, event_id, company_role_type)
    notifier = EventShipxMessageNotifier.find_by(id: notifier_id)
    event = Event.find_by(id: event_id)

    return unless notifier && event

    notifier.deliver_message(facility_ids, event, company_role_type)
  end
end
