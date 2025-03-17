class AutoDispatch
	def trigger_auto_dispatch(event)
		auto_dispatch_shipment(event) if can_event_auto_dispatch?(event)
	end

	def auto_dispatch_shipment(event)
		eventable = event.eventable
		if eventable.is_a?(TransportOrder)
			user = eventable.creator
			trip = eventable.manifests.where(status: "active").last
			lr_disptach_facility = event.event_location_facility
			# return with error event log like facility id is not present

			# Need to return from here because auto dispatch code need to change and need to implement at Lr level.
			# when all Lr get dispatch through auto dispatch then at last Lr dispatch need to dispatch the trip as well.
			# 
			# doubt : will this auto dispatch need for all, like lr level pickup and delivery eta task i created as dependent on auto dispatch
			# so is it good to make dependency or need to create independent, like for every task need one custom extension.

			# 1. find out trip from eventable Lr
			# 2. remodify the get_dispatch_facility method based on manifest stops instead of visible planned stops.
			# 3. remodify the generate failed event method as well for Lr level error
			# 4. build_dispatch_params => need to check and test if multiple lrs present in trip then how can we dispatch particular
			# 		lr without impacting other operations.
			# 5. Need to handle exception when Lr is having issues like missing rate or invoice or anything, then in that case, vehicle left
			# 		event job will get failed and not stamp on Lr, and also we will not get next lr pickup at that time.
			# 		Then handle this error and in rescue need to generate event on that lr to show error or invalid lr having this error.

			return

			return unless valid_for_dispatch?(eventable, event, trip)

			reasons = []

			reasons << "User not present" unless user.present?
			reasons << "BA not assigned" unless trip.procurement_request.present? && trip.procurement_request.booked_response.present?
			reasons << "Vehicle not assigned" unless trip.challan.present? && trip.challan.vehicle_id.present?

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
			if !valid_challan?(eventable, trip)
				generate_failed_event(eventable, ["Valid challan is not present"])
				return false
			else
				return true
			end
		else
			return false
		end
	end

	def valid_challan?(eventable, trip)
		trip&.procurement_request.present? && trip&.procurement_request&.transport_order.present? &&
				trip&.procurement_request&.transport_order.class.name == "Challan"
	end

	def get_trip_dispatch_facility(eventable, sp_facility_ids=[])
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

	def can_event_auto_dispatch?(event)
    	event.event_type == Event::VEHICLE_LEFT && (event.eventable_type.is_a?(Lr) || event.eventable_type.is_a?(TransportOrder)) && event.eventable.manifests.present?
	end
end