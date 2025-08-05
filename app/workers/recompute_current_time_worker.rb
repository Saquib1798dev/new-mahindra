class RecomputeCurrentTimeWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id, stop_id, stop_class, delay_type)
    manifest = Manifest.find_by(id: manifest_id)
    stop = stop_class.safe_constantize&.find_by(id: stop_id) if stop_id && stop_class

    return unless manifest

    manifest.recompute_current_time(stop, delay_type)
  end
end
