class LrComputeAndUpdateDeliveryDistanceDeviationWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id)
    lr = Lr.find_by(id: lr_id)
    return unless lr

    lr.compute_and_update_delivery_distance_deviation
  end
end
