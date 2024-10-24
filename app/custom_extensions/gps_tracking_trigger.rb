class GpsTrackingTrigger
	def trigger_gps_tracking_on_challan_create_or_update(params)
		challan = params[:transport_order]
		challan_event = params[:event]
		requestable = challan.requestable
		if challan.present && challan_event.present? && requestable.present?
			challan.trigger_gps_challan_event(challan_event) if challan.gps_device.present? && !(requestable.is_a?(Manifest) && requestable.can_record_google_api_distance?)
		end
	end
end