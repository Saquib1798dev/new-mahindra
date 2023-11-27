class BlueDartTrackingIntegration < ServiceProviderTrackingIntegration
  URL = 'http://www.bluedart.com/servlet/RoutingServlet'
  LOGIN_ID = 'NBM02187' # Rails.application.config.BLUE_DART_LOGIN_ID
  LICENSE_KEY = '9615fb1c41516a03503ac94649e02b64' # Rails.application.config.LICENSE_KEY
  VERSION_NO = '1.3'

  STATUS_TYPES = {'DL' => Event::DELIVERED, 'UD' => Event::IN_TRANSIT, 'IT' => Event::IN_TRANSIT, 'RT' => Event::DELIVERY_ATTEMPT_FAILED, 'RD' => Event::DELIVERY_ATTEMPT_FAILED}

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :blue_dart) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for Blue Dart") unless @url.present?
      @url.presence || BlueDartTrackingIntegration::URL
    end

    def login_id
      @login_id ||= auto_track_params[:login_id].presence || BlueDartTrackingIntegration::LOGIN_ID
    end

    def license_key
      @license_key ||= auto_track_params[:license_key].presence || BlueDartTrackingIntegration::LOGIN_ID
    end

    def user
      @user ||= User.find_by_id(auto_track_params[:user_id])
    end

    def eta_updateable?
      @eta ||= auto_track_params[:eta_updateable].presence || false
    end
  end

  def initialize(company)
    @company = company
  end

  class ApiClient
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events

    def initialize(lr)
      @lr = lr

      number = lr.secondary_transport_order.number if lr.secondary_transport_order&.service_provider&.tracking_integration_impl == BlueDartTrackingIntegration
      number = lr.number if number.blank?
      doc = get_document(number)

      raise ShipxException.new("Blank response for #{lr.number}", self) if doc.blank?
      raise ShipxException.new("Incorrect license information", self) if doc.xpath('//Error/Text').text.include? "License Mismatch."
      raise Shipx::AutotrackFailure, "Lr No. #{lr.number} is not valid" if doc.xpath('//Shipment/StatusType').text == 'NF' || doc.xpath('//Shipment').blank?

      # @waybill_no = doc.xpath('//Shipment').attribute("WaybillNo").value.to_i
      # @origin = { :city => doc.xpath('//Shipment/Origin').text, :area_code => doc.xpath('//Shipment/OriginAreaCode').text }
      # @destination = { :city => doc.xpath('//Shipment/Destination').text, :area_code => doc.xpath('//Shipment/DestinationAreaCode').text }
      @pickup_date = doc.xpath('//Shipment/PickUpDate').text.to_date
      @expected_delivery_date = doc.xpath('//Shipment/ExpectedDeliveryDate').text.to_date
      @receiver = doc.xpath('//Shipment/ReceivedBy').text
      @status = {:type => BlueDartTrackingIntegration::STATUS_TYPES[doc.xpath('//Shipment/StatusType').text], :time => (doc.xpath('//Shipment/StatusDate').text + " " + doc.xpath('//Shipment/StatusTime').text).to_datetime }
      @notes = doc.xpath('//Shipment/Instructions').text
      @events = doc.xpath('//Shipment/Scans/ScanDetail').map do |s|
        ServiceProviderTrackingIntegration::TrackingEvent.new(
          s.xpath('Scan').text,
          BlueDartTrackingIntegration::STATUS_TYPES[s.xpath('ScanType').text],
          Time.zone.parse((s.xpath('ScanDate').text + " " + s.xpath('ScanTime').text)),
          s.xpath('ScannedLocation').text,
          s.xpath('ScannedLocation').text + ":" + s.xpath('Scan').text
        )
      end
    end

    def latest_event
      @events.sort_by { |e| e.time}.pop
    end

    def delivered?
      @status[:type] == Event::DELIVERED
    end

    def delivery_attempt_failed?
      @status[:type] == Event::DELIVERY_ATTEMPT_FAILED
    end

    def event_already_recorded?
      time = latest_event.time - 2.minutes
      @lr.events.where("occurred_at >= ?", time)
                .where(event_type: [Event::DELIVERY_ATTEMPT_FAILED, Event::IN_TRANSIT])
                .present?
    end

    private
    def get_document(lr)
      query = {
        'handler' => 'tnt',
        'action' => 'custawbquery',
        'loginid' => BlueDartTrackingIntegration.login_id,
        'awb' => 'awb',
        'numbers' => lr,
        'format' => 'xml',
        'lickey' => BlueDartTrackingIntegration.license_key,
        'verno' => BlueDartTrackingIntegration::VERSION_NO,
        'scan' => '1'
      }
      res = nil
       begin
        url = BlueDartTrackingIntegration.url + '?' + query.collect { |k,v| "#{k}=#{CGI::escape(v.to_s)}" }.join('&')
        res = HttpSender.new(url,false,open_timeout: 5).get    
        #res = client.get(BlueDartTrackingIntegration::URL, query)
      rescue => e
        raise ShipxException.new("Could not connect to Blue Dart server (#{e.message})", self)
       else
        Nokogiri::XML(res.body) if res.present? && res.respond_to?(:body)
      end
    end
  end
end
