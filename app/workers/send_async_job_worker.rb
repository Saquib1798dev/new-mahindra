class SendAsyncJobWorker
  include Sidekiq::Worker

  def perform(consignment_class_name, consignment_id, params, user_id)
    consignment = consignment_class_name.constantize.find_by(id: consignment_id)
    return unless consignment
    consignment.async_confirm_lr_new(params.with_indifferent_access, user_id)
  end
end
