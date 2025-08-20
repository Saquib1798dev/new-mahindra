class EtaExtension
  def plus_one_day_on_current_eta(params)
    event = params[:event]
    return unless event&.eventable_type=="TransportOrder"
    # return unless event.event_type==Event::DISPATCHED || event&.description&.include|| event&.description&.include?("Automatic ETA computation [ETA modified")
    return unless event&.event_type==Event::DISPATCHED
    if SidekiqWorker.is_worker_active?(PlusOneDayWorker)
      Rails.logger.info("PlusOneDayWorker: running via Sidekiq")
      Rails.logger.info("PlusOneDayWorker: running via Sidekiq params #{params&.inspect}")
      Rails.logger.info("PlusOneDayWorker: running via Sidekiq event #{event&.inspect}")

      # added 30 second of delay can fetch easily events from worker it is running fast as comapred to DJ
      PlusOneDayWorker.perform_in(30.second, event&.id)
    else
      Rails.logger.info("Fallback to DelayedJob for plus_one_day")
      send_later(:plus_one_day, event)
    end
  end

  def plus_one_day(event)
    Rails.logger.info("inside EtaExtension: plus_one_day")
    lr = event.try(:eventable)
    Rails.logger.info("inside EtaExtension: plus_one_day lr: #{lr.id}")
    trip = lr.manifests.try(:first)
    return unless trip.present?
    facility_wise_sequence_map = get_new_manifest_stop_sequence_facility_wise(trip)
    Rails.logger.info("inside EtaExtension: plus_one_day facility_wise_sequence_map: #{facility_wise_sequence_map.inspect}")
    if lr.try(:original_eta).present? && lr.try(:current_eta).present?
      fc_key = lr.try(:consignee_address).try(:facility_ref1).present? ? lr.try(:consignee_address).try(:facility_ref1) : lr.try(:consignee_address).try(:code)
      stop_sequence = facility_wise_sequence_map[fc_key]
      stop_sequence = stop_sequence || 1
      unloading_hours = lr.shipper.try(:unloading_hours)
      delta = (stop_sequence)*((unloading_hours.present? ? unloading_hours : 24)/24.0).ceil()
      prev_eta = lr.try(:current_eta)
      if event.try(:event_type)==Event::DISPATCHED
        lr.original_eta = lr.try(:original_eta) + delta.days
        lr.current_eta = lr.try(:current_eta) + delta.days
        Rails.logger.info("inside EtaExtension: plus_one_day lr original_eta: #{lr.original_eta} and current_eta: #{lr.try(:current_eta)}")
      end
      lr.save!
      Event.create(eventable_type: "TransportOrder", eventable_id: lr.id,
        description: "One Day Extension added to Current ETA. #{Request.formatted_date2(prev_eta, true)} => #{Request.formatted_date2(lr.try(:current_eta), true)}.",
        event_type: Event::GENERAL, event_master_record_id: 9) if delta > 0
    end
  end

  def generate_manifest_stops_for_plus_one(trip)
    trip.generate_all_appropriate_stops(true)
    manually_resequenced = trip.can_record_geoarc_distance? && (trip.manifest_stops.sum{|ms| ms.distance.presence || 0}.to_i == 0 || (!trip.dispatched? && trip.manifest_stops.select(&:is_skipped?).present?))
    trip.recheck_stop_distance if manually_resequenced
    trip.manifest_stops
  end

  def get_new_manifest_stop_sequence_facility_wise(trip)
    trip_stops = trip.manifest_stops.present? ? trip.manifest_stops : generate_manifest_stops_for_plus_one(trip)
    trip_stops = trip_stops.select{|ts| ts.stop_type == "drop" }
    sorted_trip_stops = trip_stops.sort_by!(&:distance).uniq
    sorted_facility = {}
    count = 0 
    sorted_trip_stops.each do |trip_stop|
      fc = trip_stop.facility
      next if fc.blank?

      lr = trip_stop.transport_order
      next if lr.blank?

      fc_key = fc.facility_ref1.present? ? fc.facility_ref1 : fc.code

      Rails.logger.info("---initially #{fc_key}--#{lr.try(:current_eta)}---#{ lr.try(:current_eta)&.strftime("%A")}-")
      unless sorted_facility.keys.include?(fc_key)
        sorted_facility[fc_key] = count
          Rails.logger.info("========== final count if #{count} #{lr.try(:current_eta)&.strftime("%A")}=========")
        if lr.current_eta.present? && (lr.try(:current_eta) + count.day)&.strftime("%A") == "Sunday"
          count = count + 1
          sorted_facility[fc_key] = count
          Rails.logger.info("==========Final count if sunday #{count} now #{(lr.try(:current_eta) + count.day)} #{(lr.try(:current_eta) + count.day)&.strftime("%A")}=========")
        end

        count = count + 1
      end
    end
    Rails.logger.info("inside EtaExtension: plus_one_day sorted_facility #{sorted_facility.inspect}")
    sorted_facility    # {"S013291"=>0, "C010661"=>1} 
  end
end

  # def plus_one_day(event)
  #   lr = event.try(:eventable)
  #   trip = lr.manifests.try(:first)
  #   return unless trip.present?
  #   facility_wise_sequence_map = get_new_manifest_stop_sequence_facility_wise(trip)
  #   if lr.try(:original_eta).present? && lr.try(:current_eta).present?
  #     stop_sequence = facility_wise_sequence_map[lr.try(:consignee_address).try(:id)]
  #     unloading_hours = lr.shipper.try(:unloading_hours)
  #     delta = (stop_sequence)*((unloading_hours.present? ? unloading_hours : 24)/24.0).ceil()
  #     prev_eta = lr.try(:current_eta)
  #     if event.try(:event_type)==Event::DISPATCHED
  #       lr.original_eta = lr.try(:original_eta) + delta.days
  #       lr.current_eta = lr.try(:current_eta) + delta.days
  #     else
  #       lr.current_eta = lr.try(:current_eta) + delta.days
  #     end
  #     lr.save!
  #     Event.create(eventable_type: "TransportOrder", eventable_id: lr.id,
  #       description: "One day added to Current ETA. #{Request.formatted_date2(prev_eta, true)} => #{Request.formatted_date2(lr.try(:current_eta), true)}.",
  #       event_type: Event::GENERAL, event_master_record_id: 9) if delta > 0
  #   end
  # end