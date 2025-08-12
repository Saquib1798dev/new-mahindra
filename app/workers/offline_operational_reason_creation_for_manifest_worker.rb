class OfflineOperationalReasonCreationForManifestWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(eventable_id, eventable_class, manifest_id, challan_or_id, challan_or_class)
    eventable = eventable_class.safe_constantize&.find_by(id: eventable_id)
    manifest = Manifest.find_by(id: manifest_id)
    challan_or = challan_or_class&.safe_constantize&.find_by(id: challan_or_id)

    return unless eventable && manifest

    eventable.offline_operational_reason_creation_for_manifest_lrs(manifest, challan_or)
  end
end
