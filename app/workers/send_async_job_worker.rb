class SendAsyncJobWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(consignment_class_name, consignment_id, params, user_id)
    consignment = consignment_class_name.constantize.find(consignment_id)
    consignment.async_confirm_lr_new(params.with_indifferent_access, user_id)
  rescue ActiveRecord::RecordNotFound => e 
    Rails.logger.error "SendAsyncJobWorker: Not found ID=#{consignment_id} (#{e.class}: #{e.message})"
    raise
  end
end
