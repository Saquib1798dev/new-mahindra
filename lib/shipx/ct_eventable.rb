module CtEventable
  def execute_event!
    validate_for_upload_update!
    case
    when delivery_event? then delivery_event_upload!
    when intransit_event? then intransit_event_upload!
    when no_trace_event? then no_trace_event_upload!
    when reached_destination_event? then reached_destination_event_upload!
    end
  end

  def get_coordinate(event_location)
    city = City.city_for(event_location)
    city.set_coordinate if city.present?
    coordinate = city.coordinate if city.try(:coordinate).try(:lat).present?
    return nil if coordinate.blank?
    coordinate
  end

  def delivery_event_upload!
    eventable.assign_attributes(delivered_at: event_date,
      delivered_with_exception: delivered_with_exception,
      delivered_to_contact_name: delivered_to,
      delivery_notes: notes,
      vehicle_arrived_at_destination_at: reached_destination_at.presence || eventable.vehicle_arrived_at_destination_at,
      current_user_id: current_user_id,
      delivery_reported_by: "Control tower file upload",
      skip_late_delivery_reason: false,
      delivered_at_location: event_location,
      reason_for_delay_code_id: reason_for_delay_code_id)
    eventable.record_delivery
    close! if autoclose?
  end

  def intransit_event_upload!
    coordinate = get_coordinate(event_location)
    lat, lng = coordinate.try(:latlng)
    eventable.events.create!(location_type: "city",
       event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(eventable.class.name, Event::IN_TRANSIT).try(:id),
       event_location:  event_location,
       occurred_at: event_date,
       description: notes,
       creator_id: current_user_id,
       updater_id: current_user_id,
       lat: lat, lng: lng)

    revised_eta.present? && eventable.respond_to?(:revise_eta!) ?
        eventable.revise_eta!(revised_eta, event_date, "", current_user_id) :
        recompute_eta_if_required!(coordinate)

    close! if autoclose?
  end

  def reached_destination_event_upload!
    lat, lng = get_coordinate(event_location).try(:latlng)
    reached_destination_at = reached_destination_at.presence || event_date
    eventable.events.create!(
       event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(eventable.class.name, Event::REACHED_DESTINATION).try(:id),
       event_location:  event_location,
       occurred_at: reached_destination_at,
       description: notes,
       creator_id: current_user_id,
       updater_id: current_user_id,
       lat: lat, lng: lng)
    eventable.update_attributes!(:vehicle_arrived_at_destination_at => reached_destination_at)
    close! if autoclose?
  end

  def no_trace_event_upload!
    eventable.events.create!(
       event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(eventable.class.name, Event::NO_TRACE).try(:id),
       occurred_at: event_date,
       description: notes,
       creator_id: current_user_id,
       updater_id: current_user_id)
    close! if autoclose?
  end

  def recompute_eta_if_required!(coordinate)
    return unless auto_recompute_eta?
    if coordinate.blank?
      city = City.city_for(event_location)
      city.set_coordinate if city.present?
      coordinate = city.coordinate if city.try(:coordinate).try(:lat).present?
    end
    if SidekiqWorker.is_worker_active?(RecomputeEtaWorker)
      Rails.logger.info("Sidekiq is active - queuing RecomputeEtaWorker")
      RecomputeEtaWorker.perform_async(eventable.class.name, eventable.id, coordinate, event_date) if coordinate.try(:lat).present?
    else
      Rails.logger.info("Sidekiq not active - falling back to Delayed Job")
      eventable.send_later(:recompute_eta_from_intransit, coordinate, event_date) if coordinate.try(:lat).present?
    end
  end

  def is_full_load?
    eventable.respond_to?(:is_full_load?) && eventable.is_full_load?
  end

  def auto_recompute_eta?
    eventable.respond_to?(:auto_recompute_eta?) && eventable.auto_recompute_eta?
  end

  def delivery_event?
    event_type.present? && event_type == Ct::Task::EVENT_TYPE_DELIVERY
  end

  def intransit_event?
    event_type.present? && event_type == Ct::Task::EVENT_TYPE_INTRANSIT
  end

  def reached_destination_event?
    event_type.present? && event_type == Ct::Task::EVENT_TYPE_REACHED_DESTINATION
  end

  def no_trace_event?
    event_type.present? && event_type == Ct::Task::EVENT_TYPE_NO_TRACE
  end

  def validate_for_upload_update!
    errors = []
    errors << "Task already closed" if self.is_a?(Ct::Task) && closed?
    errors << "Invalid service provider" unless service_provider_id.present? && eventable.try(:service_provider_id) == service_provider_id.try(:to_i)
    errors << "Unknown Event Type" unless valid_event_type?
    errors << "Invalid Lr/Trip" unless eventable_match?
    errors << "Reached Destination Time Cannot be greater than Delivered Time" if delivery_event? && reached_destination_at.present? && event_date < reached_destination_at
    errors << "Event Date cannot be blank" unless event_date.present?
    errors << "Event Location cannot be blank" if intransit_event? && event_location.blank?
    errors << "Delivered to cannot be blank" if delivery_event? && delivered_to.blank?
    errors << "Notes cannot be blank if delivery exception" if delivered_with_exception && notes.blank?
    raise ShipxException.new(errors.join(", "), self) if errors.present?
  end

end
