class AutoDispatch
	def trigger_auto_dispatch(event)
		if can_event_auto_dispatch?(event)
			auto_dispatch_shipment(event)
			if SidekiqWorker.is_worker_active?(CalculateNextPickupDeliveryEtaBasedOnVehicleEventWorker)
        Rails.logger.info("AutoDispatch---trigger_auto_dispatch---CalculateNextPickupDeliveryEtaBasedOnVehicleEventWorker---")
        CalculateNextPickupDeliveryEtaBasedOnVehicleEventWorker.perform_async(event.id, false)
      else
        Rails.logger.info("AutoDispatch---trigger_auto_dispatch---DelayedJob---")
        event.send_later(:calculate_next_pickup_delivery_eta_based_on_vehicle_event)
      end
		end
	end

	def auto_dispatch_shipment(event)
		Rails.logger.info("inside auto_dispatch_shipment event: #{event&.inspect}")
		Rails.logger.info("inside auto_dispatch_shipment id: #{event&.eventable_id}")
		eventable = event.eventable
		if eventable.is_a?(TransportOrder)
			user = eventable.creator
			trip = eventable.manifests.where(status: "active").last
			lr_disptach_facility_id = event.event_location_facility_id
			return unless valid_for_dispatch?(eventable, event, trip)
			reasons = []
			reasons << "User not present" unless user.present?
			reasons << "BA not assigned" unless trip.procurement_request.present? && trip.procurement_request.booked_response.present?
			reasons << "Vehicle not assigned" unless trip.challan.present? && trip.challan.vehicle_id.present?

			trip_dispatch_fc_id = get_trip_dispatch_facility(trip, user.try(:facility_ids)) || lr_disptach_facility_id
			if !trip.dispatched?
				reasons << "Invalid/Blank Trip dispached branch" unless trip_dispatch_fc_id.present?
			end
			reasons << "Invalid/Blank Lr dispached branch" unless lr_disptach_facility_id.present?
			reasons << "Lr Dispatch branch not matched with event branch." if eventable.consignor_address_id != lr_disptach_facility_id

			if trip.invalid_lr_present?
				trip&.lrs&.each do |lr|
					next if lr&.number != eventable&.number

					errors = eventable&.first_step_common_errors
					if errors.present?
						error_message = "Lr #{eventable&.number} having errors: #{errors&.uniq&.join(", ")}"
						generate_failed_event(eventable, [error_message])
						reasons << error_message
					end
				end
			end
			return if reasons.any?
			unless eventable.dispatched?
				dispatch_lr_params = build_lr_dispatch_params(event, lr_disptach_facility_id)
				auto_dispatch_lr(eventable, dispatch_lr_params, trip)
			end
			Rails.logger.info("mytrip #{trip.id}")
			Rails.logger.info("eventable number #{eventable&.number}")
			Rails.logger.info("manifest_stops #{trip.manifest_stops}")
			Rails.logger.info("manifest_stops #{trip.manifest_stops.count}")
			if eventable&.dispatched? && !trip&.dispatched? #trip.get_first_pickup_lrs.include?(eventable)
				dispatch_trip_params = build_trip_dispatch_params(event, trip_dispatch_fc_id)
				auto_disptach_trip(trip, dispatch_trip_params)
			end
		end
	end

	def auto_dispatch_lr(eventable, dispatch_lr_params, trip)
		begin
			eventable.dispatch!(dispatch_lr_params, true, eventable.id)
			trip.update_manifest_lr_status(dispatch_lr_params[:occurred_at], eventable.id)
			Rails.logger.info("AUTO DISPATCH : Shipment: #{eventable&.number} Successfully dispatched...!")
		rescue ShipxException => e
		  Rails.logger.error("AUTO DISPATCH : Shipment: #{eventable&.number} failed with exception: #{e.message}")
		  generate_failed_event(eventable, [e.message])
		rescue StandardError => e
		  Rails.logger.error("AUTO DISPATCH : Shipment: #{eventable&.number} failed with unexpected error: #{e.message}")
		  generate_failed_event(eventable, [e.message])
		end
	end

	def auto_disptach_trip(eventable, dispatch_trip_params)
		begin
			eventable.dispatch(dispatch_trip_params)
			Rails.logger.info("AUTO DISPATCH : Shipment: #{eventable&.number} Successfully dispatched...!")
		rescue ShipxException => e
		  Rails.logger.error("AUTO DISPATCH : Shipment: #{eventable&.number} failed with exception: #{e.message}")
		  generate_failed_event(eventable, [e.message])
		rescue StandardError => e
		  Rails.logger.error("AUTO DISPATCH : Shipment: #{eventable&.number} failed with unexpected error: #{e.message}")
		  generate_failed_event(eventable, [e.message])
		end
	end

	def generate_failed_event(eventable, reasons=[])
		description = "AUTO DISPATCH: Failed to dispatch."
		description = description + "Reasons: #{reasons.join(", ")}" if reasons.any?
		eventable.create_general_event({description: description})
		Rails.logger.info("AUTO DISPATCH : Shipment: #{eventable&.number} Failed to dispatch. Reasons:: #{reasons.join(", ")}")
	end

	private

	def valid_for_dispatch?(eventable, event, trip)
		if !eventable.dispatched?
			if !valid_challan?(trip)
				generate_failed_event(eventable, ["Valid challan is not present"])
				return false
			else
				return true
			end
		else
			return false
		end
	end

	def valid_challan?(trip)
		trip&.procurement_request.present? && trip&.procurement_request&.transport_order.present? &&
				trip&.procurement_request&.transport_order.class.name == "Challan"
	end

	def get_trip_dispatch_facility(trip, sp_facility_ids=[])
		planned_stop = trip.visible_planned_stops.select { |s| s.dispatchable?(sp_facility_ids) }.first
		planned_stop.try(:facility_id)
	end

	def build_lr_dispatch_params(event, facility_id)
		{
			:event_master_record_id=>EventMasterRecord.find_by_entity_type_and_name("Lr", Lr::DISPATCHED).try(:id),
			:operational_reason_code_id=>"",
			:location_type=>"event_facility",
			:event_location_facility_id=>facility_id,
			:occurred_at=>event&.occurred_at || Time.current,
			:reported_by=>"",
			:dispatch_delay_reason_id=>"",
			:description=>"AUTO Dispatched"
		}
	end

	def build_trip_dispatch_params(event, facility_id)
		{
			:event_master_record_id=>EventMasterRecord.find_by_entity_type_and_name("Manifest", Lr::DISPATCHED).try(:id),
			:operational_reason_code_id=>"",
			:location_type=>"event_facility",
			:event_location_facility_id=>facility_id,
			:occurred_at=>event&.occurred_at || Time.current,
			:reported_by=>"",
			:dispatch_delay_reason_id=>"",
			:description=>"AUTO Dispatched"
		}
	end

	def can_event_auto_dispatch?(event)
		event.event_type == Event::VEHICLE_LEFT && ["Lr", "TransportOrder"].include?(event.eventable_type) && event.eventable.manifests.present?
	end

end