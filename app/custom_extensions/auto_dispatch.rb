class AutoDispatch
	def trigger_auto_dispatch(event)
		auto_dispatch_shipment(event) if event.event_type == Event::VEHICLE_LEFT
	end

	def auto_dispatch_shipment(event)
		eventable = event.eventable
		if eventable.class.name == "Manifest" && event&.event_location_facility_id.present?
		  if eventable&.procurement_request.present? && eventable&.procurement_request&.transport_order.present? && 
		  	eventable&.procurement_request&.transport_order.class.name == "Challan"
			  
			  dispatch_params = {:event_master_record_id=>"23",
			             :operational_reason_code_id=>"",
			             :location_type=>"event_facility",
			             :event_location_facility_id=>event&.event_location_facility_id,
			             :occurred_at=>event&.occurred_at,
			             :reported_by=>"",
			             :dispatch_delay_reason_id=>"",
			             :description=>"AUTO Dispached"
			           }
			  if eventable.dispatch(dispatch_params)
			    Rails.logger.info("AUTO DISPATCH : Shipment: #{eventable&.number} Successfully dispatched...!")
			  else
			  	eventable.create_general_event({description: "AUTO DISPATCH:::: Failed to dispatch...!"})
			    Rails.logger.info("AUTO DISPATCH : Shipment: #{eventable&.number} Failed to dispatch...!")
			  end

		  end
		end
	end	

end