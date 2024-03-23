class Oneday
  def plus_one_day_to_eta(manifest_stop)
    transport_order = TransportOrder.where(id: manifest_stop.try(:transport_order_id)).last
    Rails.logger.info("123123 -------------------> transport_order #{transport_order.inspect}")
    Rails.logger.info("123123 -------------------> manifest_stop.present? #{manifest_stop.present?}")
    Rails.logger.info("123123 -------------------> transport_order.original_eta.present? #{transport_order.original_eta.present?}")
    Rails.logger.info("123123 -------------------> transport_order.evetns.last #{transport_order.events.last.inspect}")
    if transport_order.present? &&  manifest_stop.present? && transport_order.try(:class).try(:name) == "Lr" && transport_order.original_eta.present? && transport_order.events.last.try(:description) != "One day added to ETA"
      transport_order.original_eta = transport_order.original_eta + (manifest_stop.try(:stop_sequence)).days-2.days
      transport_order.current_eta = transport_order.original_eta
      transport_order.save!
      Rails.logger.info("123123 -------------------> transport_order.original_eta (new) #{transport_order.original_eta}")
      Event.create(eventable_type: "TransportOrder", eventable_id: transport_order.id, description: "One day added to ETA", event_type: Event::GENERAL, event_master_record_id: 9)
    end
  end

  def trigger_route_plan_for_stop_sequence_for_oneday(event)
    @manifest = Manifest.where(id: event.eventable_id).first if event.eventable_type=="Manifest"
    @manifest.generate_all_appropriate_stops(true)
    manually_resequenced = @manifest.can_record_geoarc_distance? && (@manifest.manifest_stops.sum{|ms| ms.distance.presence || 0}.to_i == 0 || (!@manifest.dispatched? && @manifest.manifest_stops.select(&:is_skipped?).present?))
    @manifest.recheck_stop_distance if manually_resequenced
    @manifest_stops = @manifest.manifest_stops.sort_by(&:stop_sequence)
    @manifest_stops.each do |m_stop|
      plus_one_day_to_eta(m_stop)
    end
  end
end
