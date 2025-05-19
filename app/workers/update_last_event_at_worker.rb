class UpdateLastEventAtWorker
  include Sidekiq::Worker

  def perform(lr_id)
    lr = Lr.find_by(id: lr_id)
    return unless lr

    lr.update_last_event_at!
  end
end
