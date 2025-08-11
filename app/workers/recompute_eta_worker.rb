# app/workers/recompute_eta_worker.rb
class RecomputeEtaWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(eventable_class, eventable_id, coordinate, event_date)
    eventable = eventable_class.constantize.find_by(id: eventable_id)
    return unless eventable

    eventable.recompute_eta_from_intransit(coordinate, event_date)
  end
end
