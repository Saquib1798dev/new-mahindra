class ValidateAfterSyncWorker
  include Sidekiq::Worker

  def perform(eway_impl_class_name, eway_api_id)
    eway_impl_class_name.constantize.new.validate_after_sync(eway_api_id)
  end
end