# app/workers/update_planned_stop_departure_attributes_worker.rb
class UpdatePlannedStopDepartureAttributesWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id, planned_stop_id, user_id, reason_id, facility_id, facility_class, event_time)
    manifest = Manifest.find_by(id: manifest_id)
    planned_stop = PlannedStop.find_by(id: planned_stop_id)
    user = User.find_by(id: user_id)
    facility = facility_class&.safe_constantize&.find_by(id: facility_id) if facility_class && facility_id

    return unless manifest && planned_stop && user

    manifest.update_planned_stop_departure_attributes(
      planned_stop,
      user,
      reason_id,
      facility,
      event_time
    )
  end
end
