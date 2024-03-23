class IntutrackConsentState

  def update_consent(event)
    ch = event.eventable
    if ch.present? && ch.try(:gps_device).present? && ch.try(:gps_device).try(:service_provider).try(:gps_integration_class) == "Intutrack"
      IntutrackGpsIntegration::Consent.new(ch).transmit
    end
  end
end

