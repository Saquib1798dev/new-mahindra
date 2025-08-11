class LrSynchronizeFromPrimaryLrWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, lr_class, eta_changed)
    lr = lr_class.constantize.find_by(id: lr_id)
    return unless lr
    return unless lr.respond_to?(:synchronize_from_primary_lr)

    lr.synchronize_from_primary_lr(eta_changed)
  end
end
