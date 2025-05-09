class MuditaTrackingIntegration
  attr_accessor :company, :auto_track_user_id, :shipx_customer_id

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :mudita) || {}
    end

    def auto_track_params_for(company_id)
      company_id.present? && auto_track_params[company_id.to_s.to_sym] || auto_track_params
    end

    def url(company_id)
      url = auto_track_params_for(company_id)[:url]
      Rails.logger.warn("Mudita: No URL specified for Mudita") unless url.present?
      url
    end

    def client_id(company_id)
      client_id = auto_track_params_for(company_id)[:client_id]
      Rails.logger.warn("Mudita: No Client Id specified for Mudita") unless client_id.present?
      client_id
    end

    def client_secret(company_id)
      client_secret = auto_track_params_for(company_id)[:client_secret]
      Rails.logger.warn("Mudita: No Client Secret specified for Mudita") unless client_secret.present?
      client_secret
    end

    def refresh_token(company_id)
      refresh_token = auto_track_params_for(company_id)[:refresh_token]
      Rails.logger.warn("Mudita: No Refresh Token specified for Mudita") unless refresh_token.present?
      refresh_token
    end

    def refresh_token_url(company_id)
      (auto_track_params_for(company_id)[:refresh_token_url] + "?refresh_token=#{refresh_token(company_id)}" + "&client_id=#{client_id(company_id)}" + "&client_secret=#{client_secret(company_id)}" + "&grant_type=refresh_token")
    end

    def auth_token_file_path(company_id)
      auth_token_file_path = auto_track_params_for(company_id)[:auth_token_file_path]
      Rails.logger.warn("Mudita: No Auth Token file path for Mudita") unless auth_token_file_path.present?
      auth_token_file_path
    end

    def auth_token(company_id)
      auth_token = YAML.load_file(auth_token_file_path(company_id)).try(:[], :auth_token).presence
      auth_token ||= ActiveRecord::Base.cache_read('mudita_access_token', 2)
      auth_token = get_auth_token(company_id) if auth_token.blank? && YAML.load_file(auth_token_file_path(company_id)).try(:[], :can_update_auth) && Semaphorizer.semaphore_for!("mudita_can_update_access_token", "true")
      auth_token
    end

    def additional_params(company_id)
      auto_track_params_for(company_id)[:additional_params]
    end

    def user(company_id, company)
      return nil if company.blank?
      user_id = auto_track_params_for(company_id)[:user_id]
      user_id.present? && company.users.where(id: user_id).last || company.users.first
    end

    def can_track_manually?
      @auto_track_manually ||= auto_track_params[:auto_track_manually].presence || false
    end

    def get_auth_token(company_id)
      return unless YAML.load_file(auth_token_file_path(company_id)).try(:[], :can_update_auth)
      update_auth_token("", false, company_id)
      Rails.logger.info("Mudita Authenticate Refresh Request URL: #{refresh_token_url(company_id)}")
      res = HttpSender.new(refresh_token_url(company_id)).post_json({}.to_json)
      Rails.logger.info("Mudita Authenticate Refresh Response URL: #{res.body}")
      response_hash = JSON.parse(res.body).to_h.presence || {}
      _access_token = "Zoho-oauthtoken #{response_hash["access_token"]}"
      if Semaphorizer.semaphore_for!("mudita_access_token", _access_token)
        update_auth_token(_access_token, true, company_id)
        ActiveRecord::Base.cache_write(response_hash["expires_in"].try(:to_i), 'mudita_access_token', 2, _access_token)
      end
      _access_token
    end

    def update_auth_token(token, can_update_auth, company_id)
      begin
        _rec = YAML.load_file(auth_token_file_path(company_id))
        _rec[:auth_token] = token.to_s
        _rec[:can_update_auth] = can_update_auth unless can_update_auth.nil?
        File.open(auth_token_file_path(company_id), 'w') {|f| f.write _rec.to_yaml }
      rescue
        puts("########## Unable to update Mudita auth_token")
        Rails.logger.info("########## Unable to update Mudita auth_token")
      end
    end
  end

  def initialize(company)
    @company = company
    @shipx_customer_id = company.try(:shipx_customer).try(:id)
    @auto_track_user_id = MuditaTrackingIntegration.user(shipx_customer_id, company).try(:id)
  end

  def get_update(shipment)
   # manifest, lrs = (shipment.is_a?(Manifest) ? [shipment, shipment.added_lrs] : [nil, [shipment]])
    manifest, lrs = (shipment.is_a?(Manifest) ? [shipment, shipment.added_lrs.preload(:vehicle_reached_events)] : [nil, [shipment]])
    raise ShipxException.new("Trip is not Line Haul for Mudita #{manifest.try(:number)}", self) if manifest.present? && !manifest.line_haul?
    lrs = lrs.reject { |lr| lr.vehicle_reached_events.select { |e| e.event_location_facility_id == manifest.final_destination_facility_id }.present? } if manifest&.final_destination_facility_id.present?
    lr_statuses = get_update_from_mudita(lrs) if lrs.present?
    if lr_statuses.blank?
      if lrs.present?
        Rails.logger.warn("Blank response for Mudita #{lrs.map(&:number).join(',')}")
        lrs.each{|lr| record_no_track_event(lr) }
      end
      Ct::Task.auto_close_tracking_task(manifest, true) if manifest.present?
    else
      record_event(lrs, lr_statuses, manifest)
    end
  end

  def record_event(lrs, lr_statuses, manifest=nil)
    if manifest.present?
      unloadable_lr_numbers = lr_statuses.select{|res| res["Status"]["display_value"] == MuditaTrackingIntegrationLr::MUDITA_DELIVERED || res["Delivery_Date"].present? }.map{|res| res["Order_Number"]}
      vehicle_left_lr_response = lr_statuses.select{|res| res["Status"]["display_value"] == MuditaTrackingIntegrationLr::MUDITA_VEHICLE_LEFT && res["Delivery_Date"].blank?}
      unloadable_lrs = lrs.select{|lr| unloadable_lr_numbers.include?(lr.number)}
      #manifest.unload_lrs(unloadable_lrs, manifest.final_destination_facility, User.where(id: auto_track_user_id).last) if unloadable_lrs.present?
      record_event_lr_for_vehicle_reached(unloadable_lrs, manifest.final_destination_facility, User.where(id: auto_track_user_id).last) if unloadable_lrs.present?
      record_event_lr_level(lrs, vehicle_left_lr_response, manifest) if vehicle_left_lr_response.map{|res| res["Order_Number"]}.present?

      missing_response_lr_numbers = (lrs.map(&:number) - (unloadable_lr_numbers + vehicle_left_lr_response.map{|res| res["Order_Number"]}))
      if missing_response_lr_numbers.present?
        Rails.logger.warn("Blank response for Mudita LR# #{missing_response_lr_numbers.join(',')}")
        lrs.select{|lr| missing_response_lr_numbers.include?(lr.number)}.each{|lr| record_no_track_event(lr) }
      end
      Ct::Task.auto_close_tracking_task(manifest, true) if manifest.present?
    else
      record_event_lr_level(lrs, lr_statuses)
    end
  end

  private
  def record_event_lr_for_vehicle_reached(lrs,unloaded_at_facility=nil, user=nil)
    lrs.each do |lr|
      lr.events.create!(creator_id: user.try(:id),
        event_type: Event::VEHICLE_REACHED,
        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::VEHICLE_REACHED).try(:id),
        occurred_at: Time.current,
        event_location: unloaded_at_facility.try(:full_name),
        description: "Vehcile reached",
        event_location_facility_id: unloaded_at_facility.try(:id),
        reported_by: "Mudita Integration")
    end
  end

  def record_event_lr_level(lrs, lr_statuses, manifest=nil)
    lrs.each do |lr|
      lr_res = lr_statuses.detect { |hash| hash["Order_Number"] == lr.number }
      MuditaTrackingIntegrationLr.new(company, lr, lr_res, auto_track_user_id, manifest).process if lr_res.present?
    end
  end

  def record_no_track_event(lr)
    Lr.transaction do
      lr.events.create!(
        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::NO_TRACE).try(:id),
        occurred_at: Time.current,
        description: "Auto track, Blank Response",
        creator_id: auto_track_user_id,
        updater_id: auto_track_user_id)
    end
  end

  def get_update_from_mudita(lrs)
    res = nil
    begin
      Rails.logger.info "Mudita: request status for lrs #{lrs.map(&:number).join(", ")} Time: #{Time.now}"
       res = HttpSender.new(MuditaTrackingIntegration.url(shipx_customer_id) + "?criteria=#{lrs.map{ |lr| "Order_Number==\"#{lr.number}\"" }.join(" %7C%7C ")}", false).get(query(lrs))
      Rails.logger.info "Mudita: response status for lrs #{lrs.map(&:number).join(", ")} #{res.try(:code)} #{res.try(:body)} Time: #{Time.now}"
    rescue => e
      raise ShipxException.new("Could not connect to Mudita server (#{e.message})", self)
    end
    if res.present? && res.code == "404" && res.body.include?("No records found for the given criteria")
      res.body = ""
    elsif res.present? && res.code == "401" 
      MuditaTrackingIntegration.update_auth_token("", nil, shipx_customer_id) if YAML.load_file(MuditaTrackingIntegration.auth_token_file_path(shipx_customer_id)).try(:[], :can_update_auth)
      raise ShipxException.new("Mudita Auth token expired: #{res.try(:code)} body: #{res.try(:body)}", self)
    else
      raise ShipxException.new("Could not get update from Mudita server code: #{res.try(:code)} body: #{res.try(:body)}", self) if raise_exception?(res)
    end
    parse_response(res.body)
  end

  def query(lrs)
    query = {}
    #query['criteria'] = lrs.map{ |lr| "(Order_Number == \"#{lr.number}\")" }.join(" || ")
    query['Authorization'] = MuditaTrackingIntegration.auth_token(shipx_customer_id)
    MuditaTrackingIntegration.additional_params(shipx_customer_id).merge(query)
  end

  def raise_exception?(res)
    return true if res.blank? || res.code.blank? || res.body.blank?
    code = res.code.to_s.strip
    allowed_codes = ["200"]
    !allowed_codes.include?(code) || res.body.include?("errorlist")
  end

  def parse_response(response_body)
    return nil if response_body.blank?
    json_str = response_body.gsub(/var\s+[\S]+\s+=\s+/, '').gsub(/;$/, '')
    json = JSON.parse(json_str) if json_str.present?
    json["data"] if json.present?
  end
end

class MuditaTrackingIntegrationLr
  MUDITA_DELIVERED = "Delivered"
  MUDITA_VEHICLE_LEFT = "Picked Up & In-transit"
  STATUSES = [MUDITA_DELIVERED, MUDITA_VEHICLE_LEFT]
  attr_accessor :lr, :res, :curr_user_id

  def initialize(company, lr, res, user_id, manifest=nil)
    @company = company
    @lr, @res, @status, @manifest = lr, res, res["Status"]["display_value"], manifest
    @curr_user_id = user_id
  end

  def process
    return if lr.delivered? && lr.attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present?
    raise ShipxException.new("Invalid status for Mudita Lr #{lr.number}", self) unless STATUSES.include?(@status)
    case @status
      when MUDITA_VEHICLE_LEFT then (vehicle_left_event_recorded? ? record_no_new_update : record_vehicle_left)
      when MUDITA_DELIVERED then record_delivery_with_pod
    end
  end

  def record_delivery_with_pod
    Lr.transaction do
    	unless lr.delivered?
	      lr.record_delivery({
	        delivered_at: delivery_time,
	        delivered_to_contact_name: lr.consignee_name || 'not available',
	        current_user_id: curr_user_id,
	        delivery_reported_by: "Autotrack",
	        delivered_through: "Autotrack",
	        pending_charge_updates: "false",
	        skip_late_delivery_reason: true,
	        skip_dispatch_date_validation: 'true'
	      })
	    end
      if @res["Final_POD"].present?
        if SidekiqWorker.is_worker_active?(MuditaRecordPodWorker)
          Rails.logger.info("MuditaTrackingIntegration---record_delivery_with_pod---MuditaRecordPodWorker---")
          MuditaRecordPodWorker.perform_async(lr.id, @res["Final_POD"], curr_user_id)
        else
          Rails.logger.info("MuditaTrackingIntegration---record_delivery_with_pod---DelayedJob---")
          send_later(:record_pod, lr, @res["Final_POD"], curr_user_id)
        end
      end
      true
    end
  end

  def record_pod(lr, url, curr_user_id)
     begin
      data = HTTPClient.new.get(url).try(:body)
      extn = File.extname(url).presence
      Magick::ImageList.new.from_blob(data) if extn.blank? || extn.to_s.downcase != ".pdf" #checking validity of image
      data = TranstechHelper.resize_img(data)
      process_pod_image(lr, data, curr_user_id, extn)
    rescue => e
      raise ShipxException.new("Error while processing Mudita pod image #{e.message}", self)
    end
  end

  def process_pod_image(lr, data, curr_user_id, extn='.jpg')
    Lr.transaction do
      pod_file = File.new(File.join(Dir.tmpdir, lr.number + extn), 'w+')
      pod_file.write(data.force_encoding(Encoding::UTF_8))
      lr.attachments.create!(document: pod_file, document_type: 'EPOD', creator_id: curr_user_id, updater_id: curr_user_id, created_at: Time.current)
      lr.record_pod_event!(lr.serving_facility_at_destination, curr_user_id, Time.current, 'EPOD Copy Received', Event::EPOD_COPY_RECEIVED)
      File.unlink(pod_file)
    end
  end

  def record_vehicle_left
    Lr.transaction do
      lr.events.create!(
        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::VEHICLE_LEFT).try(:id),
        occurred_at: booking_time,
        event_location: event_location,
        description: (@manifest.present? ? "Auto tracking, #{@manifest.number}" : "Auto tracking"),
        creator_id: curr_user_id,
        updater_id: curr_user_id)
    end
  end

  def record_no_new_update
    Lr.transaction do
      lr.events.create!(
        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::NO_NEW_UPDATE).try(:id),
        occurred_at: Time.current,
        description: "Auto track, No status change",
        creator_id: curr_user_id,
        updater_id: curr_user_id)
    end
  end

  private

  def booking_date
    @booking_date ||= (@res["Booking_Date"].present? && Date.parse(@res["Booking_Date"]) || Date.today)
  end

  def booking_time
    @booking_time ||= ((booking_date == Date.today) ? Time.current : booking_date + 19.hours)
  end

  def delivery_date
    @delivery_date ||= (@res["Delivery_Date"].present? && Date.parse(@res["Delivery_Date"]) || Date.today)
  end

  def delivery_time
    @delivery_time ||= ((delivery_date == Date.today) ? Time.current : delivery_date + 19.hours)
  end

  def event_location
    @event_location ||= (@res["origin"]["display_value"].presence || '')
  end

  def vehicle_left_event_recorded?
    lr.events.detect { |e| e.event_type == Event::VEHICLE_LEFT && e.occurred_at.to_date == booking_date }.present?
  end
end
