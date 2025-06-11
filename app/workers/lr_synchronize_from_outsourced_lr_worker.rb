class LrSynchronizeFromOutsourcedLrWorker
  include Sidekiq::Worker

  def perform(lr_id, lr_class)
    lr = lr_class.constantize.find_by(id: lr_id)
    return unless lr

    lr.synchronize_from_outsourced_lr
  end
end
