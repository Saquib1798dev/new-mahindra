class RecordPlannedStopArrivalAttributesWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id, facility_id, facility_class, time, unload_delay_reason_id, unload_notes)
    manifest = Manifest.find_by(id: manifest_id)
    facility = facility_class.constantize.find_by(id: facility_id)
    return unless manifest && facility
    manifest.record_planned_stop_arrival_attributes(facility, time, unload_delay_reason_id, unload_notes)
  end
end
