class RecordPlannedStopArrivalAttributesWorker
  include Sidekiq::Worker

  def perform(manifest_id, facility_id, facility_class, time, optional_arg = nil)
    manifest = Manifest.find_by(id: caller_id)
    facility = facility_class.constantize.find_by(id: facility_id)
    return unless manifest && facility
    manifest.record_planned_stop_arrival_attributes(facility, time, optional_arg)
  end
end
