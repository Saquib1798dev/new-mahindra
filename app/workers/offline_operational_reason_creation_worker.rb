class OfflineOperationalReasonCreationWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(eventable_id, eventable_class, lr_id, lr_or_id, lr_or_class)
    eventable = eventable_class.safe_constantize&.find_by(id: eventable_id)
    lr = Lr.find_by(id: lr_id)
    lr_or = lr_or_class&.safe_constantize&.find_by(id: lr_or_id)

    return unless eventable && lr

    eventable.offline_operational_reason_creation_for_outsourced_and_outsourced_from_lr(lr, lr_or)
  end
end
