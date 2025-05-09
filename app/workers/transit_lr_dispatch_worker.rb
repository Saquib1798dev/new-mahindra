class TransitLrDispatchWorker
  include Sidekiq::Worker

  def perform(lr_id)
    lr = Lr.find_by(id: lr_id)
    return unless lr

    GatiTrackingIntegration.new.transit_lr_dispatch(lr)
  end
end
