class AutoDispatch
	def trigger_auto_dispatch(event)
		auto_dispatch_shipment(event) if event.event_type == Event::VEHICLE_LEFT
	end

	def auto_dispatch_shipment(event)
		eventable = event.eventable
		user = eventable.creator
		return unless valid_for_dispatch?(eventable, event)

		reasons = []

		reasons << "User not present" unless user.present?
		reasons << "BA not assigned" unless eventable.procurement_request.present? && eventable.procurement_request.booked_response.present?
		reasons << "Vehicle not assigned" unless eventable.challan.present? && eventable.challan.vehicle_id.present?

		fc_id = get_dispatch_facility(eventable, user.try(:facility_ids))
		reasons << "Invalid/Blank dispached branch" unless fc_id.present?
		if eventable.invalid_lr_present?
			eventable.lrs.each do |lr|
				errors = eventable.first_step_common_errors(lr)
				reasons << "Lr #{lr.number} having errors: #{errors.uniq.join(", ")}" if errors.present?
			end
		end

		return generate_failed_event(eventable, reasons) if reasons.any?

		dispatch_params = build_dispatch_params(event, fc_id)

		begin
			if eventable.dispatch(dispatch_params)
				Rails.logger.info("AUTO DISPATCH : Shipment: #{eventable&.number} Successfully dispatched...!")
			else
				error_messages = eventable.errors.full_messages.to_sentence
				Rails.logger.error("AUTO DISPATCH : Shipment: #{eventable&.number} failed with validation errors: #{error_messages}")
				generate_failed_event(eventable)
			end
		rescue ShipxException => e
		  error_message = e.message
		  Rails.logger.error("AUTO DISPATCH : Shipment: #{eventable&.number} failed with exception: #{error_message}")
		  generate_failed_event(eventable, [error_message])
		rescue StandardError => e
		  error_message = e.message
		  Rails.logger.error("AUTO DISPATCH : Shipment: #{eventable&.number} failed with unexpected error: #{error_message}")
		  generate_failed_event(eventable, [error_message])
		end
	end

	def generate_failed_event(eventable, reasons=[])
		description = "AUTO DISPATCH: Failed to dispatch."
		description = description + "Reasons: #{reasons.join(", ")}" if reasons.any?
		eventable.create_general_event({description: description})
		Rails.logger.info("AUTO DISPATCH : Shipment: #{eventable&.number} Failed to dispatch. Reasons:: #{reasons.join(", ")}")
	end

	private

	def valid_for_dispatch?(eventable, event)
		if eventable.is_a?(Manifest) && !eventable.dispatched?
			if !valid_challan?(eventable)
				generate_failed_event(eventable, ["Valid challan is not present"])
				return false
			else
				return true
			end
		else
			return false
		end
	end

	def valid_challan?(eventable)
		eventable&.procurement_request.present? && eventable&.procurement_request&.transport_order.present? &&
				eventable&.procurement_request&.transport_order.class.name == "Challan"
	end

	def get_dispatch_facility(eventable, sp_facility_ids=[])
		planned_stop = eventable.visible_planned_stops.select { |s| s.dispatchable?(sp_facility_ids) }.first
		planned_stop.try(:facility_id)
	end

	def build_dispatch_params(event, facility_id)
		{
			:event_master_record_id=>"23",
			:operational_reason_code_id=>"",
			:location_type=>"event_facility",
			:event_location_facility_id=>facility_id,
			:occurred_at=>event&.occurred_at || Time.current,
			:reported_by=>"",
			:dispatch_delay_reason_id=>"",
			:description=>"AUTO Dispached"
		}
	end
end