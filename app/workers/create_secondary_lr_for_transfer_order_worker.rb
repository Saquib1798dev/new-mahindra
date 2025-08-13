class CreateSecondaryLrForTransferOrderWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  

  def perform(klass, object_id, lr_id)
    object = klass.constantize.find_by(id: object_id)
    lr = Lr.find_by(id: lr_id)
    return unless object && lr

    object.create_secondary_lr_for_transfer_order(lr)
  end
end
