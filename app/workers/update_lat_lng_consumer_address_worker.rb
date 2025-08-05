class UpdateLatLngConsumerAddressWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, should_update)
    lr = Lr.find_by(id: lr_id)
    return unless lr

    lr.update_lat_lng_consumer_address(should_update)
  end
end
