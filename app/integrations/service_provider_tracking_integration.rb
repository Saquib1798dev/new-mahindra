class ServiceProviderTrackingIntegration
  attr_accessor :company
  def get_update(lr)
    res = self.class::ApiClient.new(lr)
    begin
      if res.delivered?
        record_delivery(res, lr)
        Rails.logger.info("Record delivery")
        company.send_later(:get_pod_image, lr) 
        if self.class.respond_to?(:image_available?) && self.class.image_available?
          if SidekiqWorker.is_worker_active?(GetPodImageWorker)
            Rails.logger.info("ServiceProviderTrackingIntegration---get_update---GetPodImageWorker---")
            GetPodImageWorker.perform_async(company.id, company.class.name, lr.id, lr.class.name)
          else
            Rails.logger.info("ServiceProviderTrackingIntegration---get_update---DelayedJob---")
            company.send_later(:get_pod_image, lr)
          end          
        end
      elsif res.event_already_recorded?
        record_no_trace_event(lr)
        Rails.logger.info("Record no trace event")
      elsif res.delivery_attempt_failed?
        record_delivery_attempt_failure(res, lr)
        Rails.logger.info("Record delivery attempt failure")
      else
        record_location(res, lr)
        update_eta(res, lr)
        Rails.logger.info("Record location")
      end
    rescue Exception => e
      Rails.logger.error("Autotrack error LR id #{lr.id} number #{lr.number} >>> " + e.inspect)
      Rails.logger.error("backtrace: " + e.backtrace.inspect) if e.respond_to?(:backtrace)
      raise Shipx::AutotrackFailure, "Unable to update LR #{lr.number} #{e.message}"
    end
  end

  def record_location(res, lr)
    data = res.try(:latest_event)
		eventable = track_eventable(lr)
    PhoneGeolocation.create!(
      reported_by: 'Auto-tracking',
      eventable_type: eventable.class.name,
      eventable_id: eventable.id,
      logged_at: data.time,
      event_type: data.type,
      event_location: data.description,
      lat: data.latitude,
      lng: data.longitude,
      temperature: data.temperature
    )
  end

	def track_eventable(lr)
		lr
	end

  def record_delivery(res, lr)
    data = res.try(:latest_event)
    lr.record_delivery({
      delivered_at: data.time,
      delivered_to_contact_name: res.receiver.presence || 'not available',
      current_user_id: self.class.user.try(:id),
      delivery_reported_by: "Autotrack",
      delivered_through: "Autotrack",
      pending_charge_updates: "false",
      skip_late_delivery_reason: true,
      delivered_at_location: data.location,
      skip_dispatch_date_validation: 'true'
    })
  end

  def record_delivery_attempt_failure(res, lr)
    data = res.try(:latest_event)
    return unless data.present?
    lr.record_delivery({
      delivery_attempt_failed: true,
      delivered_at: data.time,
      delivered_to_contact_name: res.receiver,
      current_user_id: self.class.user.try(:id),
      delivery_reported_by: "Auto tracking",
      delivered_at_location: data.location
    })
  end

  def record_no_trace_event(lr)
    lr.events.create!(
      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::NO_NEW_UPDATE).try(:id),
      occurred_at: Time.current,
      description: "Auto track no new updates",
      creator_id: self.class.user.try(:id),
      updater_id: self.class.user.try(:id)
    )
  end

  def update_eta(res, lr)
    if res.expected_delivery_date && self.class.eta_updateable? && lr.current_eta.to_date != res.expected_delivery_date.to_date
      lr.revise_eta!(res.expected_delivery_date, Time.current, 'Updated by autotrack', self.class.user)
    end
  end

  TrackingEvent = Struct.new(:scan, :type, :time, :location, :description, :latitude, :longitude, :temperature)
end

# { :lr_no => Integer,
#   :pickup_date => DateTime ,
#   :origin => { :city => String, :area_code => String },
#   :destination => { :city => String, :area_code => String },
#   :product => {:product_type => String},
#   :sender => String,
#   :receiver => String,
#   :expected_delivery_date => Date,
#   :weight => Float,
#   :status => {:type => String, :time => DateTime },
#   :notes => String,
#   :events => {
#       :code => String,
#       :type => String,
#       :time => DateTime,
#       :location => String,
#       :description => String
#      }
# }
