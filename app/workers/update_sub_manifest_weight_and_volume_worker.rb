class UpdateSubManifestWeightAndVolumeWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id, planned_stop_id)
    manifest = Manifest.find_by(id: manifest_id)
    planned_stop = PlannedStop.find_by(id: planned_stop_id)

    return unless manifest && planned_stop

    manifest.update_sub_manifest_weight_and_volume(planned_stop)
  end
end
