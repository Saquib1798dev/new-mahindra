class GatiTrackingIntegration < ServiceProviderTrackingIntegration
  URL = 'http://www.gatikwe.com/webservices/gatixmldkttrack.jsp'

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :gati) || {}
    end

    def eta_updateable?
      @eta ||= auto_track_params[:eta_updateable].presence || false
    end

    def can_track_manually?
      @can_track_manually ||= auto_track_params[:can_track_manually].presence || false
    end

    def map_status_type(status_type)
      case status_type
      when 'DDLVD'
        Event::DELIVERED
      when "TCSOU", "TCSEO", "TCAER", "TCADO", "DDPVD", "DUNDL"
        Event::IN_TRANSIT
      when "DKTAD"
        Event::VEHICLE_REACHED
      end
    end

    def user
      @user ||= User.find_by_id(auto_track_params[:user_id])
    end

    def image_available?
      @image_available ||= auto_track_params[:image_available].presence || false
    end

    def pincode_url
      @pincode_url ||= auto_track_params[:pincode_url]
      Rails.logger.warn("gati: No url specified for created") unless @pincode_url.present?
      @pincode_url
    end

    def reqid
      @reqid ||= auto_track_params[:reqid]
      Rails.logger.warn("gati: No auth token specified") unless @reqid.present?
      @reqid
    end

    def dispatch_url
      @dispatch_url ||= auto_track_params[:dispatch_url]
      Rails.logger.warn("gati: No url specified for created") unless @dispatch_url.present?
      @dispatch_url
    end

    def company_id
      @company_id ||= auto_track_params[:company_id]
      Rails.logger.warn("gati: No url specified for created") unless @company_id.present?
      @company_id
    end

    def region
      @region ||= Company.find_by_id(company_id).try(:shipx_customer).try(:regions)&.find_by_name("GATI PINCODES")
      Rails.logger.warn("gati: No Region specified for GATI") unless @region.present?
      @region
    end
    
    def invalid_region
      @invalid_region ||= Company.find_by_id(company_id).try(:shipx_customer).try(:regions)&.find_by_name("GATI INVALID PINCODES")
      Rails.logger.warn("gati: No Region specified for GATI") unless @region.present?
      @invalid_region
    end

    def tracking_url
      @tracking_url ||= auto_track_params[:tracking_url]
      Rails.logger.warn("gati: No tracking url specified for created") unless @tracking_url.present?
      @tracking_url
    end

    def users_to_mail
      @users_to_mail ||= auto_track_params[:users_to_mail]
      Rails.logger.warn("gati: No users_to_mail specified for created") unless @users_to_mail.present?
      @users_to_mail
    end

    def cust_code
      @cust_code ||= auto_track_params[:cust_code].presence || "30220001"
      Rails.logger.warn("gati: No Cust Code specified for Tracking") unless @cust_code.present?
      @cust_code
    end

    def contact_email
      @contact_email ||= auto_track_params[:contact_email].presence || "MLLCT@malinator.com"
      @contact_email
    end
  end

  def initialize(company=nil)
    @company = company
  end

  def pincode_validation(pincode)
    region = GatiTrackingIntegration.region
    invalid_region = GatiTrackingIntegration.invalid_region
    pincode_url = GatiTrackingIntegration.pincode_url + "?reqid=#{GatiTrackingIntegration.reqid}"
    validity = region.try(:pincodes).try(:include?, pincode)
    unless validity 
      unless invalid_region.try(:pincodes).try(:include?, pincode)
        res = HttpSender.new(pincode_url + "&pincode=#{pincode}").post_json({}.to_json)
        error_msg = JSON.parse(res.body).to_h.try(:[], "errmsg")
        if SidekiqWorker.is_worker_active?(NotifyUserWorker)
          Rails.logger.info("GatiTrackingIntegration---pincode_validation---NotifyUserWorker---")
          NotifyUserWorker.perform_async({pincode: pincode}.to_json, JSON.parse(res.body))
        else
          Rails.logger.info("GatiTrackingIntegration---pincode_validation---DelayedJob---")
          notify_user({pincode: pincode}.to_json, JSON.parse(res.body)).delay
        end
        if error_msg.present? && invalid_region.present?
          region_detail = invalid_region.region_details.build
          region_detail.pincode = pincode
          region_detail.save
        elsif region.present?
          region_detail = region.region_details.build 
          region_detail.pincode = pincode
          region_detail.reference = JSON.parse(res.body).to_h["serviceDtls"].try(:first).try(:[], "locationCode")
          region_detail.save
          validity = true
        end
      end
    end
    validity
  end

  # Extension.create(extension_point: "service_provider_manifest_confirmed", role: "service_provider", company_id: ShipxCustomerID, class_name: "GatiTrackingIntegration", method_name: "validate_pincodes_of_trip")
  def validate_pincodes_of_trip(params)
    event = params.is_a?(Event) ? params : params[:event]
    user = params.is_a?(Event) ? event.creator : params[:user]
    return unless event.event_type == Event::CONFIRMED
    manifest = event.eventable
    return unless manifest.is_a?(Manifest) && manifest.challan_service_provider_id == GatiTrackingIntegration.company_id
    Rails.logger.info("GATI : Confirm Trip #{manifest.number}")
    manifest.lrs.group_by(&:consignee_pin).each do |pincode, lrs|
      validity = pincode_validation(pincode)
      unless validity 
        lrs.each{|lr| lr.consignment_holds.create!(hold_type: ConsignmentHold::HOLD_ON_MATERIAL)}
      else
        lrs.each do |lr|
          if SidekiqWorker.is_worker_active?(LrUpdateWorker)
            Rails.logger.info("GatiTrackingIntegration---validate_pincodes_of_trip---LrUpdateWorker---")
            LrUpdateWorker.perform_async(lr.id, user.id, manifest.id)
          else
            Rails.logger.info("GatiTrackingIntegration---validate_pincodes_of_trip---DelayedJob---")
            send_later(:lr_update, lr, user, manifest)
          end          
        end
      end
    end
  end

  def lr_update(lr, user, manifest)
    if manifest.outsourced_delivery? && lr.secondary_transport_order.blank?
      facility_id = manifest.origin_facility_id
      lr.generate_last_mile_lrs_with_error_handling!(user.try(:id), facility_id, manifest.secondary_service_provider, nil, nil, true, false)
      sec_lr = lr.secondary_transport_order
      return if sec_lr.blank?
      lr.display_package_items.map(&:destroy) if lr.display_package_items.present?
      lr.generate_package_items
    end
    if SidekiqWorker.is_worker_active?(TransitLrDispatchWorker)
      Rails.logger.info("GatiTrackingIntegration---lr_update---TransitLrDispatchWorker---")
      TransitLrDispatchWorker.perform_async(lr.id)
    else
      Rails.logger.info("GatiTrackingIntegration---lr_update---DelayedJob---")
      send_later(:transit_lr_dispatch, lr)
    end    
  end

  # Extension for PTL lr to last-mile lr creation
  # Extension.create(extension_point: "validate_lr_on_create", role: "service_provider", company_id: GatiTrackingIntegration.company_id, class_name: "GatiTrackingIntegration", method_name: "validate_pincodes_of_lr")
  def validate_pincodes_of_lr(params)
    lr = params[:lr]
    unless lr.requestable.respond_to?(:delivery_trip_id) && lr.requestable.try(:delivery_trip_id).present?
      pincode = lr.consignee_pin
      validity = pincode_validation(pincode)
    else
      validity = true
    end
    unless validity
      lr.errors.add(:base, "Pincode #{pincode} is not Serviced by GATI: #{error_msg}")
    else
      region = GatiTrackingIntegration.region
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["origin_code"] = region.region_details.find_by_pincode(lr.consignor_pin).try(:reference)
      data["destination_code"] = region.region_details.find_by_pincode(lr.consignee_pin).try(:reference)
      additional_ref.data = data
      additional_ref.save
      Rails.logger.info("GATI : Package Item Generation Entered")
      lr.requestable.display_package_items.map(&:destroy) if lr.requestable.display_package_items.present?
      requestable = lr.requestable
      if SidekiqWorker.is_worker_active?(GeneratePackageItemsWorker)
        Rails.logger.info("GatiTrackingIntegration---validate_pincodes_of_lr---GeneratePackageItemsWorker---")
        GeneratePackageItemsWorker.perform_async(requestable.id, requestable.class.name)
      else
        Rails.logger.info("GatiTrackingIntegration---validate_pincodes_of_lr---DelayedJob---")
        requestable.send_later(:generate_package_items)
      end
    end
  end

  # Extension for custom-package number
  # Extension.create(extension_point: "lr_extended_properties", role: "service_provider", company_id: ShipxCustomerID, class_name: "GatiTrackingIntegration", method_name: "custom_package_labels")
  def custom_package_labels(lr)
    return unless lr.delivery_challan.present? && lr.delivery_challan.service_provider_id == GatiTrackingIntegration.company_id
    custom_package_labels = []
    custom_lr_ranges = Company.find_by_id(GatiTrackingIntegration.company_id)&.custom_ranges&.where(reference: "package_range")
    return if custom_lr_ranges.blank?
    Rails.logger.info("GATI : Package pass ; Lr => #{lr.id}")
    lr.display_lr_contents.each do |lr_content|
      (0..lr_content.no_of_packages.to_i).to_a.each do |i|
        number = nil
        custom_lr_ranges.each do |range|
          number = NumericRange.next(range)
          break if number.present?
        end
        custom_package_labels << number
      end
    end
    {custom_package_labels: custom_package_labels}
  end

  # Extension on Dispatch of Gati LR & Trip
  # Extension.create(extension_point: "validate_event_on_create", role: "service_provider", company_id: ShipxCustomerID, class_name: "GatiTrackingIntegration", method_name: "transit_dispatch")
  def transit_dispatch(params)
    event = params[:event]
    return unless event.event_type == Event::DISPATCHED
    eventable = event.eventable
    return unless eventable.is_a?(Lr) || eventable.is_a?(Manifest)
    challan = (eventable.respond_to?(:delivery_challan) && eventable.delivery_challan) || (eventable.delivery? && eventable.challan)
    return unless challan.present? && challan.service_provider_id == GatiTrackingIntegration.company_id
    if eventable.is_a?(Lr)
      transit_lr_dispatch(eventable, event)
    elsif eventable.is_a?(Manifest)
      if eventable.lrs.detect{|lr| lr.secondary_transport_order.blank?}.present? || eventable.lrs.detect{|lr| lr.consignment_holds.where(hold_type: ConsignmentHold::HOLD_ON_MATERIAL).present? }.present?
        event.errors.add(:base, "GATI LR Dispatch Request Pending")
      end
    end
  end

  def transit_lr_dispatch(lr, event=nil)
    return if lr.events.where('description like ?', 'GATI Dispatch Request Ran successfully.%').present?
    docket_no = lr.secondary_transport_order.is_a?(Lr) ? lr.secondary_transport_order.number : ""
    dispatch_url = GatiTrackingIntegration.dispatch_url 
    charged_weight = lr.volumetric_weight_input.to_f > 0 ? lr.volumetric_weight_input.to_f.round(2) : lr.actual_weight.to_f.round(2)
    eta_date = lr.try(:display_delivery_appointment_slot).present? ? lr.current_eta.try(:strftime, "%d-%m-%Y %H:%M:%S") : ""
    dispatch_json = {
      custCode: GatiTrackingIntegration.cust_code, pickupRequest: lr.ready_for_pickup_at.try(:strftime, "%d-%m-%Y %H:%M:%S"),  
      details: [{docketNo: docket_no, declCargoVal: lr.consignment_value.to_f.round(2), actualWt: lr.actual_weight.to_f.round(2),
                chargedWt: charged_weight,orderNo: lr.number, codAmt: lr.cod_amount, receiverName: lr.consignee_company.try(:name),
                shipperCode: GatiTrackingIntegration.cust_code, 
                goodsCode: "101", receiverCode: "99999", codInFavourOf: "", receiverAdd4: "", receiverPhoneNo: "", goodsDesc: "", locationCode: "",
                receiverAdd1: lr.consignee_address.try(:address_line1).presence || ".",receiverAdd2: lr.consignee_address.try(:address_line2).presence || ".",receiverAdd3: lr.consignee_address.try(:address_line3),
                receiverCity: lr.consignee_city, receiverMobileNo: lr.consignee_address.try(:contact_user_phone).presence || "9999999999",
                receiverEmail: lr.consignee_address.try(:contact_user_email).presence || GatiTrackingIntegration.contact_email, receiverPinCode: lr.consignee_pin,noOfPkgs: lr.number_of_packages,
                fromPkgNo: lr.display_package_items.try(:first).try(:label), toPkgNo: lr.display_package_items.try(:last).try(:label),
                pkgDetails: {pkginfo: 
                  lr.display_package_items.map do |pd|
                    content = pd.lr_content       
                    {pkgNo: pd.label, pkgLn: (content.length.presence || 1),pkgBr: (content.width.presence || 1),pkgHt: (content.height.presence || 1),pkgWt: content.weight_in_kgs == 0 ? 1 : content.weight_in_kgs}
                  end
                },
                prodServCode: lr.service.transportation_mode == Service::TRANSPORT_MODE_AIR ? "2" : "1",custVendCode: lr.consignor_address.try(:code),
                consignorGSTINNo: lr.consignor_address.try(:gst_no),ReceiverGSTINNo: lr.consignee_address.try(:gst_no), 
                EWAYBILL: lr.eway_bill,EWB_EXP_DT: (lr.eway_bill_expiry_date.try(:split, ',').presence || []).try(:first).try(:to_date).try(:strftime, '%d-%m-%Y').presence || "",
                CustDeliveyDate: eta_date, SPL_Instruction: lr.display_delivery_appointment_slot.presence || "",
                bookingBasis: "2", UOM: "CC", deliveryStn: ""
    }]}.to_json
    Rails.logger.info("GATI : Dispatch Request: #{dispatch_json}")
    res = HttpSender.new(dispatch_url).post_json(dispatch_json)
    Rails.logger.info("GATI : Dispatch Request:  => #{JSON.parse(dispatch_json)} Response: #{JSON.parse(res.body)}")
    if SidekiqWorker.is_worker_active?(NotifyUserWorker)
      Rails.logger.info("GatiTrackingIntegration---transit_lr_dispatch---NotifyUserWorker---")
      NotifyUserWorker.perform_async(dispatch_json, res.body.to_s)
    else
      Rails.logger.info("GatiTrackingIntegration---transit_lr_dispatch---DelayedJob---")
      notify_user(dispatch_json, JSON.parse(res.body)).delay
    end    
    msg = JSON.parse(res.body).to_h["details"].try(:first).try(:[], "errmsg")
    valid = JSON.parse(res.body).to_h["reqcnt"].try(:to_s) == "1"
    unless valid 
      lr.try(:create_general_event, {reported_by: "GATI API", description: "Gati Dispatch Request Failed: #{msg}"})
      if event.present?
        event.errors.add(:base, "Gati Dispatch Request Failed: #{msg}")
      else
        lr.consignment_holds.create!(hold_type: ConsignmentHold::HOLD_ON_MATERIAL)
      end
    else
      lr.consignment_holds.where(hold_type: ConsignmentHold::HOLD_ON_MATERIAL).delete_all if event.blank?
      lr.create_general_event({reported_by: "GATI API", description: "GATI Dispatch Request Ran successfully. Response: #{msg}"})
    end
    return true
  end

  def notify_user(request_json, response_json)
    emails = GatiTrackingIntegration.users_to_mail
    return unless emails.present?
    content = "<br/>GATI Request: <br/>#{request_json} <br/><br/> Response: <br/>#{response_json} <br/>"
    company = ShipxCustomer.try(:first).try(:company)

    if SidekiqWorker.is_worker_active?(MailWithAttachmentsWorker)
      Rails.logger.info("GatiTrackingIntegration---notify_user---MailWithAttachmentsWorker---")
      MailWithAttachmentsWorker.perform_async(company&.id, emails, "GATI : LR creation Request & Response", content, [])
    else
      Rails.logger.info("GatiTrackingIntegration---notify_user---DelayedJob---")
      NotificationMailer.send_later(:mail_with_attachments, company, emails, "GATI : LR creation Request & Response", content, [])
    end
    
  end

  def get_pod_image(lr)
    url = pod_image_url(lr)
    raise ShipxException.new("pod image url is not available; url: #{url}", self) unless url.present? && url.size > 7
    begin
      data = HTTPClient.new.get(url).try(:body)
      Magick::ImageList.new.from_blob(data) #checking validity of image
      process_pod_image(lr, data)
    rescue => e
      raise ShipxException.new("Error while processing pod image #{e.message}", self)
    end
  end

  def process_pod_image(lr, data)
    Lr.transaction do
      pod_file = File.new(File.join(Dir.tmpdir, lr.number + '.tiff'), 'w+')
      pod_file.write(data)
      lr.attachments.create!(document: pod_file, document_type: 'EPOD', creator: self.class.user, created_at: Time.current)
      lr.record_pod_event!(lr.serving_facility_at_destination, self.class.user.try(:id), Time.current, 'EPOD Copy Received', Event::EPOD_COPY_RECEIVED)
      File.unlink(pod_file)
    end
  end

  def pod_image_url(lr)
    begin
      doc = get_document(lr)
      pod_url = doc["Gatiresponse"].try(:[], "dktinfo").try(:first).try(:[], "POD")
    rescue
      nil # just return nothing
    end
  end

  class ApiClient
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events

    def initialize(lr)
      @lr = lr

      doc = get_document(lr)

      raise ShipxException.new("Blank response for #{lr.number}", self) if doc.blank?
      error_msg = doc["Gatiresponse"].try(:[], "dktinfo").detect{|l| l["errmsg"].present? }.try(:[], "errmsg")
      if error_msg.present?
        @expected_delivery_date, @receiver, @status = nil
        @events = [ ServiceProviderTrackingIntegration::TrackingEvent.new(
            error_msg, Event::NO_NEW_UPDATE, Time.zone.parse(Time.now.to_s), '', error_msg
        )]
      else
        @expected_delivery_date = doc["Gatiresponse"]["dktinfo"].try(:first).try(:[], "ASSURED_DELIVERY_DATE").to_date
        @receiver = doc["Gatiresponse"]["dktinfo"].try(:first).try(:[], "RECEIVER_NAME")
        @status = doc["Gatiresponse"]["dktinfo"].try(:first).try(:[], "DOCKET_STATUS")
        @events = doc["Gatiresponse"]["dktinfo"].try(:first).try(:[], "TRANSIT_DTLS").map do |s|
          ServiceProviderTrackingIntegration::TrackingEvent.new(
            s['INTRANSIT_STATUS'],
            map_status_type(s['INTRANSIT_STATUS_CODE']),
            Time.zone.parse((s['INTRANSIT_DATE'] + " " + s['INTRANSIT_TIME'])),
            s['INTRANSIT_LOCATION'],
            s["INTRANSIT_STATUS"] + ' ' + s['INTRANSIT_LOCATION'] + ' ' + s['REASON_DESC']
          )
        end
      end
    end

    def latest_event
      @events.sort_by { |e| e.time}.pop
    end

    def delivered?
      latest_event.type == Event::DELIVERED
    end

    def delivery_attempt_failed?
      latest_event.type == Event::DELIVERY_ATTEMPT_FAILED
    end

    def event_already_recorded?
      time = latest_event.time - 2.minutes
      @lr.events.where("occurred_at >= ?", time)
                .where(event_type: Event::IN_TRANSIT)
                .present?
    end

    private
    def get_document(lr)
      docket_no = lr.secondary_transport_order.is_a?(Lr) ? lr.secondary_transport_order.number : ""
      tracking_url = GatiTrackingIntegration.tracking_url + "p1=#{docket_no}&p2=#{GatiTrackingIntegration.reqid}"
      # query = { 'p1' => docket_no, 'p2' => GatiTrackingIntegration.reqid }
      res = nil
      begin
        res = HttpSender.new(tracking_url).get
        # uri = URI.parse(GatiTrackingIntegration.tracking_url)
        # Net::HTTP.start(uri.host, uri.port, open_timeout: 5) do |http|
        #   request = Net::HTTP::Get.new(uri.path)
        #   request.set_form_data(query)
        #   request = Net::HTTP::Get.new(uri.path+ '?' + request.body)
        #   res = http.request(request)
        # end
      rescue => e
        raise ShipxException.new("GATI Could not connect to Gati server (#{e.message})", self)
      else
        Rails.logger.info("GATI : Tracking Update #{res.body}")
        JSON.parse(res.body) if res.present? && res.respond_to?(:body)
      end
    end
  end
end


# Extension.create(extension_point: "service_provider_manifest_confirmed", role: "service_provider", company_id: ShipxCustomerID, class_name: "GatiTrackingIntegration", method_name: "validate_pincodes_of_trip")
# Extension.create(extension_point: "validate_event_on_create", role: "service_provider", company_id: ShipxCustomerID, class_name: "GatiTrackingIntegration", method_name: "transit_dispatch")
# Extension.create(extension_point: "lr_extended_properties", role: "service_provider", company_id: ShipxCustomerID, class_name: "GatiTrackingIntegration", method_name: "custom_package_labels")
# Extension.create(extension_point: "validate_lr_on_create", role: "service_provider", company_id: GatiTrackingIntegration.company_id, class_name: "GatiTrackingIntegration", method_name: "validate_pincodes_of_lr")
# Extension.create(extension_point: "service_provider_manifest_confirmed", role: "service_provider", company_id: ShipxCustomerID, class_name: "GatiTrackingIntegration", method_name: "validate_pincodes_of_trip")