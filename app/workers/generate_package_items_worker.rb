class GeneratePackageItemsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  
  def perform(requestable_id, requestable_class)
    requestable = requestable_class.constantize.find_by(id: requestable_id)
    return unless requestable

    requestable.generate_package_items
  end
end
