class SendConsentRequestWorker
  include Sidekiq::Worker

  def perform(consignment_class_name, consignment_id, params, user_id)
    consignment = consignment_class_name.constantize.find_by(id: consignment_id)
    return unless consignment

    consignment.async_confirm_lr_new(params, user_id)
  end
end
