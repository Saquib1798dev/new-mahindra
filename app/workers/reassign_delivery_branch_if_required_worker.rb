class ReassignDeliveryBranchIfRequiredWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, eventable_id, eventable_class)
    lr = Lr.find_by(id: lr_id)
    eventable = eventable_class.safe_constantize&.find_by(id: eventable_id)
    return unless lr && eventable

    lr.reassign_delivery_branch_if_required(eventable)
  end
end
