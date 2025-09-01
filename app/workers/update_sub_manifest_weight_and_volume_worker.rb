class UpdateSubManifestWeightAndVolumeWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id, planned_stop_id)
    manifest = Manifest.find(manifest_id)
    planned_stop = PlannedStop.find(planned_stop_id)
    manifest.update_sub_manifest_weight_and_volume(planned_stop)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "UpdateSubManifestWeightAndVolumeWorker: Not found ID=#{planned_stop_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end 
end
