class BelNotifier
  attr_accessor :shipment

  class << self
    def bel_params
      return @bel_params if @bel_params
      begin
        _params = YAML.load_file('app/custom_extensions/bel_params.yml')
      rescue
        puts("########## Unable to load bel config")
        Rails.logger.info("########## Unable to load bel config")
        _params = Hash.new
      end
      @bel_params = _params[:bel]
      Rails.logger.warn("BEL: No url specified") unless @bel_params.present?
      @bel_params
    end

    def url
      @url ||= bel_params[:url]
      Rails.logger.warn("BEL: No url specified for created") unless @url.present?
      @url
    end

    def base_auth_user
      @base_auth_user ||= bel_params[:base_auth_user]
      Rails.logger.warn("BEL: No base_auth_user specified for created") unless @base_auth_user.present?
      @base_auth_user
    end

    def base_auth_password
      @base_auth_password ||= bel_params[:base_auth_password]
      Rails.logger.warn("BEL: No base_auth_password specified for created") unless @base_auth_password.present?
      @base_auth_password
    end

    def api_key
      @api_key ||= bel_params[:api_key]
      Rails.logger.warn("BEL: No auth token specified") unless @api_key.present?
      @api_key
    end

    def transportercode
      @transportercode ||= bel_params[:transportercode]
      Rails.logger.warn("BEL: No transporter code specified") unless @transportercode.present?
      @transportercode
    end
  end

  def bel_after_lr_create(params)
    lr = params[:lr]
    return if lr.blank?
    Rails.logger.info "BEL: bel_after_lr_create #{lr.id}"
    f = lr.consignee_address.try(:inventory_facility)
    if f.present? && f.company_id == 2 && lr.serving_facility_at_origin_id == 2 && lr.serving_facility_at_destination_id == 2
      lr.serving_facility_at_origin_id = f.id
      lr.serving_facility_at_destination_id = f.id
      lr.save
      Rails.logger.info "BEL: bel_after_lr_create #{lr.id} | Success"
    else
      Rails.logger.info "BEL: bel_after_lr_create #{lr.id} | Invalid"
    end
  end

  def notify_dispatch(event)
    @shipment = event.eventable
    raise ShipxException.new("BEL: Shipment was Blank", self) if shipment.blank? || request_json.blank?
    return Rails.logger.info("BEL: Already Sending Challan Info done: #{shipment.try(:id)} --> #{Time.current}") if shipment.events.where(event_type: Event::GENERAL, description: "Sucessfully posted to BEL").present?
    transmit_data
  end

  #def notify_challan_created(event)
  #  ch = event.eventable
  #  return if ch.blank? || !ch.requestable.is_a?(Quote) || ch.requestable.shipper_id != 208254
  #  quote = ch.requestable
  #  emails = [quote.additional_email, quote.consignor_email, quote.consignor_user.try(:email)].compact
  #  if emails.present?
  #    Rails.logger.info "BEL: Email trigger for challan creation #{Time.current} #{emails.join(', ')}"
  #    shipment.delay.generate_pdf_and_send_email(emails, quote.shipper, ch.creator)
  #  end
  #end

  def notify_challan_created(event)
    ch = event.eventable
    return if ch.blank? || !ch.requestable.is_a?(Quote) || ch.requestable.shipper_id != 208254
    quote = ch.requestable
    users = [quote.consignor_user, ch.managed_by_branch.users].flatten.compact.uniq.select{|u| ["Dispatch Operations - 1", "Dispatch Operation + Exception", "Dispatch Operation + Additional Rate"].include?(u.privilege_group.try(:name)) }
    emails = users.select{|u| u.notify_by_email? && u.email != "23207383@mahindra.com"}.map(&:email).compact
    emails += [quote.additional_email, quote.consignor_email].compact
    if emails.present?
      Rails.logger.info "BEL: Email trigger for challan creation #{ch.number} | Quote #{ch.requestable.number} #{Time.current} #{emails.join(', ')}"

      if SidekiqWorker.is_worker_active?(GeneratePdfSendMailChallanWorker)
        Rails.logger.info("bel-notifier---GeneratePdfSendMailWorker---")
        GeneratePdfSendMailChallanWorker.perform_async(ch.class.name, ch.id, emails, quote.shipper.id, ch.creator.id)
      else
        Rails.logger.info("challan-controller---delayed-job---")
        ch.delay.generate_pdf_and_send_email(emails, quote.shipper, ch.creator)
      end
    end

    mobile_nos = users.select{|u| u.notify_by_sms? }.map(&:mobile_number).compact
    mobile_nos += [quote.additional_mobile, quote.consignor_phone].compact

    if mobile_nos.present?
      Rails.logger.info "BEL: SMS trigger for challan creation #{ch.number} | Quote #{ch.requestable.number} #{Time.current} #{mobile_nos.join(', ')}"
      mobile_nos.each do |num|
        phone_1       = TranstechHelper.normalize_phone(num)
        content_1     = event.sms_content(EventNotificationSubscription::SERVICE_USER)
        sender_id_1   = event.sms_sender_id
        customer_id_1 = event.shipx_customer.id
        if SidekiqWorker.is_worker_active?(EventSmsWorker)
          Rails.logger.info("EventSmsWorker: sending SMS (Call 1) via Sidekiq")
          EventSmsWorker.perform_async(phone_1, content_1, sender_id_1, customer_id_1)
        else
          Rails.logger.info("EventSmsNotifier: fallback to DelayedJob (Call 1)")
          EventSmsNotifier.new.send_later(:send_sms, phone_1, content_1, sender_id_1, customer_id_1)
        end
      end
    end
  end

   def notify_request_booked(event, _retry=true)
    quote = event.eventable
    return if quote.blank? || quote.shipper_id != 208254
    if quote.booked_response.blank?
      return nil unless _retry
      if SidekiqWorker.is_worker_active?(NotifyRequestBookedWorker)
        Rails.logger.info("BelNotifier---notify_request_booked---NotifyRequestBookedWorker")
        return NotifyRequestBookedWorker.perform_in(1.minute, self.id, event.id, false)
      else
        Rails.logger.info("BelNotifier---notify_request_booked---DelayedJob")
        return self.send_later_with_options({ run_at: 1.minute.since }, :notify_request_booked, event, false)
      end
    end

    # return (_retry ? self.send_later_with_options({run_at: 1.minutes.since}, :notify_request_booked, event, false) : nil) if quote.booked_response.blank?
    users = [quote.consignor_user, quote.booked_response.serving_facility.users].flatten.compact.uniq.select{|u| ["Dispatch Operations - 1", "Dispatch Operation + Exception", "Dispatch Operation + Additional Rate"].include?(u.privilege_group.try(:name)) }
    emails = users.select{|u| u.notify_by_email? && u.email != "23207383@mahindra.com" }.map(&:email).compact
    emails += [quote.additional_email, quote.consignor_email, "belpre.primary@mahindra.com","westsouth-preprimary@mahindra.com","kumar.krishan9@mahindra.com","thakur.pravin@mahindra.com"].compact
    if emails.present?
      Rails.logger.info "BEL: Email trigger for request booked Quote #{quote.number} #{Time.current} #{emails.join(', ')}"
      if SidekiqWorker.is_worker_active?(SendQuoteSummaryMailWorker)
        Rails.logger.info("BelNotifier-custom_extensions-notify_request_booked---SendQuoteSummaryMailWorker---")
        SendQuoteSummaryMailWorker.perform_async(quote.id, emails)
      else
        Rails.logger.info("BelNotifier-custom_extensions-notify_request_booked---delayed-job---")
        quote.delay.send_quote_summary_mail(quote, emails)
      end
    end

    mobile_nos = users.select{|u| u.notify_by_sms? }.map(&:mobile_number).compact
    mobile_nos += [quote.additional_mobile, quote.consignor_phone].compact

    if mobile_nos.present?
      Rails.logger.info "BEL: SMS trigger for request booked Quote #{quote.number} #{Time.current} #{mobile_nos.join(', ')}"
      mobile_nos.each do |num|
        phone_2       = TranstechHelper.normalize_phone(num)
        content_2     = event.sms_content(EventNotificationSubscription::SERVICE_USER)
        sender_id_2   = event.sms_sender_id
        customer_id_2 = event.shipx_customer.id
      
        if SidekiqWorker.is_worker_active?(EventSmsWorker)
          Rails.logger.info("EventSmsWorker: sending SMS (Call 2) via Sidekiq")
          EventSmsWorker.perform_async(phone_2, content_2, sender_id_2, customer_id_2)
        else
          Rails.logger.info("EventSmsNotifier: fallback to DelayedJob (Call 2)")
          EventSmsNotifier.new.send_later(:send_sms, phone_2, content_2, sender_id_2, customer_id_2)
        end
      end
    end
  end

  def transmit_data

    Rails.logger.info "BEL: Sending Challan Transport: #{shipment.try(:id)} --> #{Time.current}"
    res = HttpSender.new(BelNotifier.url).post_json(request_json, {}, {user: BelNotifier.base_auth_user, password: BelNotifier.base_auth_password})
    Rails.logger.info "BEL: Input: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

    if raise_exception?(res)
      raise ShipxException.new("BEL: Cannot login to error message: #{res.message}", self)
    else
      shipment.create_general_event({description: "Sucessfully posted to BEL"})
    end
  end

  def translate_manage_company_request(params)
    #states = {"JK" => "Jammu and Kashmir","HP" => "Himachal Pradesh","PB" => "Punjab","CH" => "Chandigarh","UA" => "Uttarakhand","HR" => "Haryana","DL" => "Delhi","RJ" => "Rajasthan","UP" => "Uttar Pradesh","BR" => "Bihar","SK" => "Sikkim","AR" => "Arunachal Pradesh","NL" => "Nagaland","MN" => "Manipur","MZ" => "Mizoram","TR" => "Tripura","ML" => "Meghalaya","AS" => "Assam","WB" => "West Bengal","JH" => "Jharkhand","OR" => "Odisha","CG" => "Chhattisgarh","MP" => "Madhya Pradesh","GJ" => "Gujarat","DD" => "Daman and Diu","DN" => "Dadra and Nagar Haveli","MH" => "Maharashtra","KA" => "Karnataka","GA" => "Goa","LD" => "Lakshadweep","KL" => "Kerala","TN" => "Tamil Nadu","PY" => "Puducherry","AN" => "Andaman and Nicobar Islands","TG" => "Telangana","AP" => "Andhra Pradesh","LA" => "Ladakh","OT" => "OTHER TERRITORY","OC" => "OTHER COUNTRY"}
    states = {"Andhra" => "Andhra Pradesh","Arunachal" => "Arunachal Pradesh","ASSAM" => "Assam","Bihar" => "Bihar","Chattisgrh" => "Chhattisgarh","Goa" => "Goa","Gujarat" => "Gujarat","Haryana" => "Haryana","Himachal" => "Himachal Pradesh","Jharkhand" => "Jharkhand","Karnataka" => "Karnataka","Kerala" => "Kerala","Madhya Prd" => "Madhya Pradesh","Maharashtr" => "Maharashtra","Manipur" => "Manipur","Meghalaya" => "Meghalaya","Mizoram" => "Mizoram","Nagaland" => "Nagaland","Orissa" => "Odisha","Punjab" => "Punjab","Rajasthan" => "Rajasthan","Sikkim" => "Sikkim","Tamil Nadu" => "Tamil Nadu","Telangana" => "Telangana","Tripura" => "Tripura","Uttar Prad" => "Uttar Pradesh","Uttranchal" => "Uttarakhand","West Bengl" => "West Bengal"}
    r_bel_params = params.try(:[], :params)
    return r_bel_params if r_bel_params.blank?
    email_trigger = false
    Rails.logger.info("BEL MC: Request Params --> #{r_bel_params}")
    r_bel_params["company"] = r_bel_params["company"].reject{|k,v| k == "state" }
    _customer = Company.find(208254).customers.where(code: r_bel_params["company"]["code"]).last
    if _customer.present? && _customer.name.gsub(/\s+/, "") == r_bel_params["company"]["name"].gsub(/\s+/, "")
      r_bel_params["company"]["name"] = _customer.name
    end
    f_attrs = r_bel_params["company"]["facilities_attributes"].map do |f_attr|
      f_attr["state"] = states[f_attr["state"]].presence || f_attr["state"] if f_attr["state"].present?
     if !TranstechHelper.valid_pin?(f_attr["pin"], f_attr["state"]) || City.where(name: f_attr["city"], state: f_attr["state"]).blank? || PinCode.where(code: f_attr["pin"]).where("name = ? OR city = ? OR taluk = ? OR district = ?",  f_attr["city"], f_attr["city"], f_attr["city"], f_attr["city"]).blank?
       f = _customer.present? ? (f_attr["code"] ? Facility.where(code: f_attr["code"], company_id: _customer.id).last : f_attr["name"] ? Facility.where(name: f_attr["name"], company_id: _customer.id).last : nil) : nil
       f_attr["pin"] = f.try(:pin).presence || "000000"
       f_attr["city"] = f.try(:city).presence || "Unknown"
       f_attr["state"] = f.try(:state).presence || "Unknown"
       email_trigger = true
     end
      u_attrs = f_attr["users_attributes"].map do |u_attr|
        u_attr["email"] = "" if u_attr["email"].match(/^[A-Z0-9._%-]+@([A-Z0-9-]+\.)+[A-Z]{2,4}$/i).blank? 
        if u_attr["email"].present? && r_bel_params["company"]["code"]
          user = User.find_by_email(u_attr["email"])
          u_attr["email"] = "" if user.present? && user.company_code.to_s != r_bel_params["company"]["code"]
        end
        u_attr["mobile_number"] = "9999999999" unless TranstechHelper.valid_for_country?(["+91", u_attr["mobile_number"].to_s].join, "IN")
        email_trigger = true
        u_attr
      end
      f_attr["users_attributes"] = u_attrs
      f_attr
    end
    translate_create_consignment_error_response({original_params: params}) if email_trigger
    r_bel_params["company"]["facilities_attributes"] = f_attrs.presence || []
    Rails.logger.info("BEL MC Processed Params --> #{r_bel_params}")
    r_bel_params[:params] = r_bel_params
  end

  def translate_create_consignment_request(r_bel_params)
    r_bel_params = r_bel_params.try(:[], :params)
    return r_bel_params if r_bel_params.blank?
    valid_unit_types = ConsignmentContent.road_unit_types(Company.find(2))
    Rails.logger.info("BEL CC: Request Params --> #{r_bel_params}")
    _errors = []
    r_bel_params["consignment"]["from_challan_id"] = get_from_challan_id(r_bel_params["consignment"])
    r_bel_params["consignment"]["vehicle_number"] = ""
    lr_content_attrs = r_bel_params["consignment"]["consignment_contents"]["consignment_content"].map do |lr_content_attr|
      attrs = lr_content_attr.reject{|k,v| ["cases", "units" "uom"].include?(k)}
      valid_unit_type = valid_unit_types.detect{|u| u.downcase == lr_content_attr["uom"].to_s.downcase}
      if lr_content_attr["cases"].to_f > 0
        attrs["units"] = lr_content_attr["cases"]
        attrs["unit_type"] = valid_unit_type.presence || "Cartons"
      else
        attrs["unit_type"] = valid_unit_type.presence || "Units"
      end
      if r_bel_params["consignment"]["reference_number_1"] == "Pre-Primary Movement"
        attrs["delivery_number"] = attrs["delivery_number"] + '-' + r_bel_params["consignment"]["consignor_company_code"].to_s + r_bel_params["consignment"]["consignor_facility_code"].to_s
      end
      attrs
    end
    r_bel_params["consignment"]["consignment_contents"]["consignment_content"] = lr_content_attrs.presence || []

    lr_invoice_attrs = r_bel_params["consignment"]["consignment_invoices"]["consignment_invoice"].map do |lr_invoice_attr|
      attrs = lr_invoice_attr
      attrs["weight"] = 1 if attrs["weight"].to_f < 0.001
      attrs["additional_refs"]["volumetric_weight"] = attrs["billable_weight"]
      #attrs["billable_weight"] = nil if attrs["billable_weight"].to_i.zero?
      #attrs["billable_weight"] = attrs["weight"] if (attrs["billable_weight"].to_f > 0 && (attrs["weight"].to_f > attrs["billable_weight"].to_f))
      attrs["invoice_value"] = attrs["invoice_value"].to_f.round(2)
      attrs["weight"] = attrs["weight"].to_f.round(2)
      attrs["billable_weight"] = [attrs["weight"].to_f.round(2), attrs["billable_weight"].to_f.round(2)].max
      attrs["pickable_units"] = attrs["total_case_packs"]
      if r_bel_params["consignment"]["reference_number_1"] == "Pre-Primary Movement"
        attrs["delivery_number"] = attrs["delivery_number"] + '-' + r_bel_params["consignment"]["consignor_company_code"].to_s + r_bel_params["consignment"]["consignor_facility_code"].to_s
      end
      attrs
    end
    Rails.logger.info("BEL CC Processed 1st Params --> #{r_bel_params}")
    r_bel_params, r_bel_params["consignment"]["consignment_invoices"]["consignment_invoice"] = get_ready_for_pickup_at(lr_invoice_attrs, r_bel_params)
    #r_bel_params["consignment"]["ready_for_pickup_at"], r_bel_params["consignment"]["consignment_invoices"]["consignment_invoice"] = get_ready_for_pickup_at(lr_invoice_attrs, r_bel_params)
    #r_bel_params["consignment"]["consignment_invoices"]["consignment_invoice"] = lr_invoice_attrs
    #r_bel_params["consignment"]["ready_for_pickup_at"] = get_ready_for_pickup_at(lr_invoice_attrs, r_bel_params)
    Rails.logger.info("BEL CC Processed Params --> #{r_bel_params}")
    r_bel_params[:params] = r_bel_params
  end

  def translate_additional_ref_request(r_bel_params)
    r_bel_params = r_bel_params.try(:[], :params)
    return r_bel_params if r_bel_params.blank?
    Rails.logger.info("BEL MA: Request Params --> #{r_bel_params}")
    if r_bel_params["additional_ref"]["entity_type"] == "ConsignmentInvoice" && r_bel_params["additional_ref"]["number"].present?
      r_bel_params["additional_ref"]["id"] = ConsignmentInvoice.joins(:lr).where(delivery_order_number: r_bel_params["additional_ref"]["number"]).where('transport_orders.shipper_id = ? AND transport_orders.state <> ?', 208254, Lr::CANCELED).last.try(:id).presence || ""
      r_bel_params["additional_ref"]["number"] = ""
    end
    Rails.logger.info("BEL MA Processed Params --> #{r_bel_params}")
    r_bel_params[:params] = r_bel_params
  end

  def get_ready_for_pickup_at(lr_invoice_attrs, r_bel_params)
    # order_date = lr_invoice_attrs.map{|l| l["additional_refs"].try(:[], "order_date").try(:to_datetime)}.try(:max)
    _order_date = nil
    sla_facility = nil
    _lr_invoice_attrs = []
    distance=0
    consignor_facility = Facility.where(code: r_bel_params["consignment"]["consignor_facility_code"]).last
    orig_coordinate = consignor_facility.try(:coordinate)
    consignee_facility = Facility.where(code: r_bel_params["consignment"]["consignee_facility_code"]).last
    dest_coordinate = consignee_facility.try(:coordinate)
    orig_coordinate ||= get_coordinate(r_bel_params["consignment"]["consignor_city"], r_bel_params["consignment"]["consignor_state"])
    dest_coordinate ||= get_coordinate(r_bel_params["consignment"]["consignee_city"], r_bel_params["consignment"]["consignee_state"])
    distance = orig_coordinate.p2p_distance_to(dest_coordinate) if orig_coordinate.present? && dest_coordinate.present?
    r_bel_params["consignment"]["distance"] = distance
    r_bel_params["consignment"]["additional_refs"] = {"distance_type" => (distance.present? && distance < 60 ? "In City" : "Up Country")}
    sla_facility = [consignor_facility, consignee_facility].compact.detect{|f| f.company_id == 208254}.try(:inventory_facility)
    sla_facility ||= Company.find_by_id(208254).try(:primary_facility).try(:inventory_facility)
    #next if sla_facility.blank? #Time.zone.parse(order_date.strftime('%d-%m-%Y %H:%M')) 
    sla_activity = sla_facility.present? ?
              (distance < 60 ?
                sla_facility.try(:activity_slas).where(activity: "Pickup", next_activity1: "City Dispatch").first :
                sla_facility.try(:activity_slas).where(activity: "Pickup", next_activity1: "Up county dispatch").first) : nil
    lr_invoice_attrs.each do |l|
      _lr_invoice_attrs << l
      order_date = Time.zone.parse(l["additional_refs"].try(:[], "order_date").try(:to_datetime).try(:strftime, '%d-%m-%Y %H:%M')) if l["additional_refs"].try(:[], "order_date").present?
      #order_date = (order_date + 2000.years) if order_date.present? && order_date.year.to_s.length == 2
      order_date = order_date.to_s.sub('0021', '2021').to_datetime if order_date.present? && order_date.year.to_s.length == 2
      _order_date = _order_date.blank? ? order_date : (_order_date > order_date ? _order_date : order_date)
      next if sla_activity.blank?
      if order_date.present?
        if order_date < Time.zone.parse(order_date.to_date.to_s + " " + sla_activity.cut_off_time)
          order_date = Time.zone.parse(order_date.to_date.to_s + " " + sla_activity.cut_off_time)
          cut_off = "IN"
        elsif order_date.between?(Time.zone.parse(order_date.to_date.to_s + " " + sla_activity.cut_off_time), Time.zone.parse(order_date.to_date.to_s + " " + sla_activity.next_activity1_target_time))
          cut_off = "IN"
        else
          order_date = Time.zone.parse(order_date.to_date.to_s + ' ' + sla_activity.cut_off_time) + 1.days
          cut_off = "AFTER"
        end
        _order_date = _order_date.blank? ? order_date : (_order_date > order_date ? _order_date : order_date)
        _lr_invoice_attrs.last["additional_refs"]["cut_off"] = cut_off
      end
    end
    Rails.logger.info("BEL CC READY_FOR_PICKUP Params --> #{_lr_invoice_attrs}")
    _order_date = get_calendar_based_order_date(_order_date, sla_facility, r_bel_params) if _order_date.present?
    #[_order_date.presence || r_bel_params["consignment"]["ready_for_pickup_at"], _lr_invoice_attrs]
    r_bel_params["consignment"]["ready_for_pickup_at"] = _order_date.presence || r_bel_params["consignment"]["ready_for_pickup_at"]
    [r_bel_params, _lr_invoice_attrs]
  end  

  def get_calendar_based_order_date(date, sla_activity, r_bel_params)
    mll = Company.find_by_id(2)
    pso_id = mll.provided_service_option_list.detect{|ps| ps.first.downcase == r_bel_params["consignment"]["service_option"].downcase }.try(:last)
    return date if sla_activity.blank? || pso_id.blank?
    pickup_calendar = sla_activity.try(:pickup_calendar_for, pso_id).try(:pickup_calendar).presence || mll.serviced_states.joins(:state).where("states.name = ?", sla_activity.try(:state).presence || r_bel_params["consignment"]["consignor_state"]).last.try(:pickup_calendar, pso_id)
    return date unless pickup_calendar.present?

    if pickup_calendar.open_on_day?(date)
      if pickup_calendar.within_regular_working_hours?(date)
        return date
      elsif pickup_calendar.before_opening_time?(date)
        return pickup_calendar.opening_time_on_date(date)
      end
    end

    loop do
      date = date + 1.day
      return pickup_calendar.opening_time_on_date(date) if pickup_calendar.open_on_day?(date)
    end
  end

  def get_coordinate(city='', state='')
    if city.present? && state.present?
      c=City.where(name: city, state: state).last
      c.coordinate
    else
      nil
    end
  end

  def translate_create_consignment_response(params)
    Rails.logger.info("BEL CC: Response Params --> #{params}")
    attrs = JSON.parse(params[:response_body])
    lr = Lr.find_by_id(attrs.try(:[], "consignment").try(:[], "id"))
    if lr.present?
      lr.try(:compute_and_set_etas)
      attrs["consignment"]["invoice_number"] = lr.invoice_number
      params[:response_body] = attrs.to_json
      content = "<br/>BEL Request: <br/>#{params[:original_params]} <br/><br/> Response: <br/>#{params[:response_body]} <br/>"
      #content = lr.events.first.email_content(EventNotificationSubscription::SERVICE_USER)
      if params[:original_params]["consignment"].try(:[], "reference_number_1") == "Pre-Primary Movement"
        mail_ids = ["BELPRE.PRIMARY@mahindra.com", "WEST&SOUTH-PREPRIMARY@mahindra.com", "THAKUR.PRAVIN@mahindra.com", "KUMAR.KRISHAN9@mahindra.com", "HENRIQUES.KOSTNER1@mahindra.com", "senthil.p@shipx.in"] 
      	users = User.where(email: mail_ids)
	email_ids = (mail_ids - users.map(&:email)) + users.select{|u| !u.is_disabled? && u.notify_by_email}.map(&:email)
      else
        email_ids = [] #["HENRIQUES.KOSTNER1@mahindra.com", "senthil.p@shipx.in", "BAKSHI.PARVINDER@mahindra.com", "OMBASE.BHAGWAT@mahindra.com"]
      end

      if SidekiqWorker.is_worker_active?(SendCustomNotificationEmailWorker)
        Rails.logger.info("custom-extension-ba_notifier sidekiq-success---SendCustomNotificationEmailWorker---")
        SendCustomNotificationEmailWorker.perform_async("Company",2, email_ids, "BEL - PROD - Success - #{params[:original_params]["action"].to_s.try(:titleize)} #{params[:original_params]["controller"].to_s.split('/').last.try(:titleize)} Request & Response", content) if email_ids.present?
      else
        Rails.logger.info("custom-extension-ba_notifier-success---delayed-job---")
        CustomNotificationMailer.send_later_with_options({queue: 'custom_mail'}, :mail_with_attachments, Company.find(2), email_ids, "BEL - PROD - Success - #{params[:original_params]["action"].to_s.try(:titleize)} #{params[:original_params]["controller"].to_s.split('/').last.try(:titleize)} Request & Response", content.html_safe, []) if email_ids.present?
      end 
    end
    return params
  end
 
  def translate_create_consignment_error_response(param)
    content = "<br/>BEL Request: <br/>#{param[:original_params]} <br/><br/> Response: <br/>#{param[:response_body]} <br/>"
    email_ids = ["#{ENV['MLLIT_EMAIL']}"]
    if param[:original_params]["company"].present?
      email_ids << "M360SHIPX.SUPPORT@mllltd.zohodesk.com"
    end
    if SidekiqWorker.is_worker_active?(SendCustomNotificationEmailWorker)
      Rails.logger.info("custom-extension-ba_notifier sidekiq---SendCustomNotificationEmailWorker---")
      SendCustomNotificationEmailWorker.perform_async(
        "Company",
        2, 
        email_ids, 
        "BEL - PROD - Error - #{param[:original_params]["action"].to_s.try(:titleize)} #{param[:original_params]["controller"].to_s.split('/').last.try(:titleize)} Request & Response", 
        content
      ) if param[:original_params]["consignment"].present? || param[:original_params]["company"].present?
    else
      Rails.logger.info("custom-extension-ba_notifier---delayed-job---")
      CustomNotificationMailer.send_later_with_options(
        {queue: 'custom_mail'}, 
        :mail_with_attachments, 
        Company.find(2), 
        email_ids, 
        "BEL - PROD - Error - #{param[:original_params]["action"].to_s.try(:titleize)} #{param[:original_params]["controller"].to_s.split('/').last.try(:titleize)} Request & Response", 
        content.html_safe, 
        []
      ) if param[:original_params]["consignment"].present? || param[:original_params]["company"].present?
    end
    
    response = param[:response_body]
  end

  def translate_create_pickup_request(r_bel_params)
    r_bel_params = r_bel_params.try(:[], :params)
    return r_bel_params if r_bel_params.blank?
    valid_unit_types = ConsignmentContent.road_unit_types(Company.find(2))
    Rails.logger.info("BEL PR: Request Params --> #{r_bel_params}")
    lr_content_attrs = r_bel_params["request"]["consignment_contents_attributes"]["consignment_content"].map do |lr_content_attr|
      attrs = lr_content_attr.reject{|k,v| ["cases", "units" "uom"].include?(k)}
      valid_unit_type = valid_unit_types.detect{|u| u.downcase == lr_content_attr["uom"].to_s.downcase}
      if lr_content_attr["cases"].to_f > 0
        attrs["units"] = lr_content_attr["cases"]
        attrs["unit_type"] = valid_unit_type.presence || "Cartons"
      else
        attrs["unit_type"] = valid_unit_type.presence || "Units"
      end
      attrs
    end
    r_bel_params["request"]["consignment_contents_attributes"]["consignment_content"] = lr_content_attrs
    r_bel_params[:params] = r_bel_params
  end

  def custom_eta_base_date(obj)
    date = obj.consignment_invoice.map{|ci| date = ci.additional_ref_with_config["order_date"]["value"]; date.present? && date.is_date? ? Time.parse(date) : nil  }.compact.max.presence
    Rails.logger.info "BEL ETA Base date: TO ID #{obj.id} --> #{date}"
    {custom_eta_base_date: date}
  end

  def bel_custom_rateable_units(params)
    rating_rule = params[:rating_rule]
    lr = params[:rateable]
    if rating_rule.unit_is_item_uom? && lr.is_a?(Lr)
      lr.additional_ref_data["inner_units"].to_f if lr.additional_ref_data["inner_units"].to_f > 0.0
    end
  end

  def set_movement_type(params)
    lr = params[:lr]
    Rails.logger.info "BEL: Set Movement start: #{lr.try(:id)} #{lr.try(:additional_ref).try(:data).try(:[], "movement_type")}--> #{Time.current}"
    return if lr.blank?# || (lr.additional_ref.try(:data).present? && ["Primary", "Pre-Primary", "Secondary"].include?(lr.additional_ref.try(:data).try(:[], "movement_type")))
    origin, origin_company = lr.try(:consignor_address), lr.try(:consignor_company)
    destination, destination_company = lr.try(:consignee_address), lr.try(:consignee_company)
    ids = Company.find_by_id(208254).customers.pluck('companies.id')
    _type = ""
    if origin.blank?
      _type = "Secondary return"
    elsif destination.blank?
      _type = "Secondary"
    elsif origin.try(:company_id) == 208254
      if destination.try(:company_id) == 208254
        _type = "Primary"
      elsif ids.include?(destination.try(:company_id))
        _type = destination_company.tags.map(&:tag).include?('bajaj_vendor') ? "Pre-primary return" : "Secondary"
      end
    elsif destination.try(:company_id) == 208254
      if ids.include?(origin.try(:company_id))
        _type = origin_company.tags.map(&:tag).include?('bajaj_vendor') ? "Pre-primary" : "Secondary return"
      end
    else
      _type = "Secondary"
    end

    distance = 0
    distance = lr.origin_coordinate.p2p_distance_to(lr.destination_coordinate) if lr.origin_coordinate.present? && lr.destination_coordinate.present?
    distance_type = distance < 60 ? "In City" : "Up Country"
    lr.distance = distance
    data = lr.additional_ref.try(:data).presence || {}
    return if lr.additional_ref_with_config["movement_type"].blank?
    data["movement_type"] = _type
    data["distance_type"] = distance_type
    ref = lr.additional_ref
    Rails.logger.info "BEL: Set Movement start: #{lr.try(:id)} #{data["movement_type"]}--> #{Time.current}"
    if ref.present?
      lr.additional_ref.update_attributes({data: data})
    else
      ref = lr.build_additional_ref({data: data})
      ref.save
    end
    #lr.mark_foc! if _type != "Secondary" && lr.automatic_charge_computation_required?
    lr.add_hold_status!({'hold_type'=> "Consignee Address Hold", 'remarks'=>"Auto added by system because of Invalid consignee address"}) if destination.present? && (destination.pin == "000000" || destination.city == "Unknown" || destination.state == "Unknown") && !lr.holds.map(&:hold_type).include?("Consignee Address Hold")
    if lr.contents.detect{|lc| lc.uom != 'feet'}.present?
       lr.contents.map{|lc| lc.update_attributes(uom: 'feet') }
    end
  end

  def validate_bel_on_create(params)
    lr = params[:lr]
    return unless lr.original_shipper_id == 208254
    validate_bel(lr)
  end

  def set_movement_type_on_change(params)
    lr = params[:lr]
    if (lr.changes.keys & ['consignee_company_id', 'consignor_company_id', 'consignor_address_id', 'consignee_address_id']).present?
      set_movement_type(params)
      lr.procurement_request.destroy if lr.created? && lr.procurement_request.present? && lr.procurement_request.delivery_area == " [000000]"
    elsif lr.contents.map(&:changed).flatten.present?
      validate_bel(lr)
    end
  end

  def validate_bel(eventable, event=nil)
    return unless eventable.is_a?(Lr) || eventable.is_a?(Manifest)
    return unless eventable.original_shipper_id == 208254
    errors = []
    return true if eventable.created_at.present? && eventable.created_at.present? &&  eventable.created_at < Time.zone.parse("14-10-2021 16:00:00")
    if eventable.is_a?(Lr)
      lr = eventable
      inv_nums = lr.master_lr.consignment_invoice.map(&:invoice_number)
      lcs = lr.contents.select{|lc| (lc.inventory_reference.blank? || !inv_nums.include?(lc.inventory_reference)) && lc.delivery_order_number.blank? }
      errors << ("BEL: Blank/Invalid Product reference #{lcs.map(&:inventory_reference).join(', ')}") if lcs.present?
      missed_inv_nums = lr.master_lr.consignment_invoice.select{|ci| !(lr.contents.map(&:inventory_reference).compact.include?(ci.invoice_number) || lr.contents.map(&:delivery_order_number).compact.include?(ci.delivery_order_number)) }
      errors << ("BEL: #{missed_inv_nums.map(&:invoice_number).join(', ')} Invoice number should have Product line") if missed_inv_nums.present? && !(lr.respond_to?(:parent_lr) && lr.parent_lr.present? && (lr.parent_lr.request_rto? || lr.parent_lr.split?))
      #inv_nums = lr.master_lr.consignment_invoice.select{|inv| inv.pickable_units.to_i < 1 }.map(&:invoice_number)
      #errors << ("BEL: Pickable units should be greater than zero for #{inv_nums.join(', ')}") if inv_nums.present? && lr.master_lr.additional_ref.try(:data).try(:[], 'movement_type') != "Pre-Primary"
      #errors << ("BEL: Blank/Invalid Movement type") if lr.master_lr.additional_ref.try(:data).try(:[], 'movement_type').blank? || !["Primary", "Pre-Primary", "Secondary"].include?(lr.master_lr.additional_ref.try(:data).try(:[], 'movement_type'))
    elsif eventable.is_a?(Manifest)
      eventable.lrs.preload([:additional_ref, :consignment_invoice, :lr_contents, {outsourced_from_lr: [:additional_ref, :consignment_invoice, :lr_contents]}]).each do |lr|
        inv_nums = lr.master_lr.consignment_invoice.map(&:invoice_number)
        lcs = lr.contents.select{|lc| (lc.inventory_reference.blank? || !inv_nums.include?(lc.inventory_reference)) && lc.delivery_order_number.blank? }
        errors << ("BEL: Lr# #{lr.number} please enter valid inventory reference #{lcs.map(&:inventory_reference).join(', ')}") if lcs.present?
        inv_nums = lr.master_lr.consignment_invoice.select{|inv| inv.pickable_units.to_i < 1 }.map(&:invoice_number)
        errors << ("BEL: Lr# #{lr.number} Pickable units should be greater than zero for #{inv_nums.join(', ')}") if inv_nums.present? && lr.master_lr.additional_ref.try(:data).try(:[], 'movement_type') != "Pre-Primary"
        errors << ("BEL: Lr# #{lr.number} Blank/Invalid Movement type") if lr.master_lr.additional_ref.try(:data).try(:[], 'movement_type').blank? || !["Primary", "Pre-Primary", "Secondary"].include?(lr.master_lr.additional_ref.try(:data).try(:[], 'movement_type'))
      end
    end
    errors.map{|_err| (event.presence || eventable).errors.add(:base, _err) } if errors.compact.uniq.present?
  end

  def facility_update(event)
    facility = event.eventable
    return if facility.company_id == 2 || facility.company.is_a?(ServiceProvider)
    update_to_pay_lr(event)
    return unless facility.company.vendors.map(&:id).include?(208254)
    Rails.logger.info "BEL: FU #{facility.try(:id)}"
    return if facility.pin == "000000" || facility.city == "Unknown" || facility.state == "Unknown"
    audit = facility.audits.where("audited_changes like '%000000%' OR audited_changes like '%Unknown%'").last
    return if audit.blank? || (audit.created_at - event.created_at) > 1
    Lr.where(state: [Lr::CREATED, Lr::PICKUP_RECORDED], service_provider_id: 2, shipper_id: 208254, consignee_address_id: facility.id).where("created_at > ?", facility.created_at).preload(:holds).each do |lr|
      Rails.logger.info "BEL: FU #{facility.try(:id)} | #{lr.id}"
      Lr.transaction do
        lr.send(:add_consignee_address_from_facility)
        lr.save!
        lr.remove_hold_status!({'hold_type' => "Consignee Address Hold", 'remarks' => 'AutoRemoved by System'}) if lr.holds.map(&:hold_type).include?("Consignee Address Hold")
      end
    end
  end
 
  def update_to_pay_lr(event)
    facility = event.eventable
    return unless Lr.where(consignee_company_id: facility.company_id, consignee_address_id: facility.id, payment_mode: Lr::TO_PAY).exists?
    audit = facility.audits.where("audited_changes like '%Tin%' OR audited_changes like '%Gst no%'").last
    return if audit.present? && (audit.created_at - event.created_at) >= 1
    Lr.where(state: [Lr::CREATED, Lr::PICKUP_RECORDED, Lr::DISPATCHED], service_provider_id: 2, consignee_company_id: facility.company_id, consignee_address_id: facility.id, payment_mode: Lr::TO_PAY).where("created_at > ?", facility.created_at).preload(:holds).each do |lr|
      Rails.logger.info "MLL TO_PAY: FU #{facility.try(:id)} | #{lr.id}"
      Lr.transaction do
        if facility.tin.present? && facility.gst_no.present?
          lr.remove_hold_status!({'hold_type' => "To-Pay", 'remarks' => 'AutoRemoved by System'}) if lr.holds.map(&:hold_type).include?("To-Pay")
        else
          lr.add_hold_status!({'hold_type'=> "To-Pay", 'remarks'=>"Auto added by system because of blank GST or PAN no"}) unless lr.holds.map(&:hold_type).include?("To-Pay")
        end
      end
    end
  end

  private

  def request_json
    request_json = {}
    request_json[:api_key] = BelNotifier.api_key
    request_json[:item] = {SYNC_LR_LIST: shipment.consignment_invoice.select{|ci| ci.invoice_number.present? }.map{|ci| request_lr_json(ci) }}
    request_json.to_json
  end

  def request_lr_json(ci)
    request_lr_json = {}
    request_lr_json[:invoice_number] = ci.invoice_number
    request_lr_json[:lr_number] = shipment.number
    request_lr_json[:lr_date] = (shipment.ready_for_pickup_at.presence || shipment.created_at).strftime("%d/%m/%Y")
    request_lr_json[:trucktype] = shipment.truck_category_name
    request_lr_json[:loadtype] = ""
    request_lr_json[:ewaybillno] = ci.eway_bill_number
    request_lr_json[:ewaybilldate] = (ci.eway_bill_expiry_date.presence || shipment.ready_for_pickup_at.presence || shipment.created_at).strftime("%d/%m/%Y")
    request_lr_json[:transportercode] = BelNotifier.transportercode
    request_lr_json[:vehicle_number] = shipment.sec_tro_or_last_delivery_lane_manifest.try(:vehicle).try(:registration_number)
    request_lr_json
  end

  def raise_exception?(res)
    return true if res.try(:code).to_s.strip != '200'
    data = JSON.parse(res.body)
    data.blank? || data["StatusCode"].to_s.strip != "200" || (data["ResponseMessage"].to_s.strip == "Fail" && data["Result"].detect{|h| h["message"] == "This Invoice is Synced" }.blank?)
  end

  def get_from_challan_id(r_bel_params)
    return nil if r_bel_params["vehicle_number"].blank?
    chs = Challan.where(shipper_id: (r_bel_params["service_provider_id"].presence || 2), state: Lr::CREATED).joins(:vehicle).where("vehicles.registration_number = ?", TranstechHelper.sanitize_str(r_bel_params["vehicle_number"].try(:upcase)))
    chs.detect{|ch| 
      q = ch.requestable; 
      q.is_a?(Request) && 
      [Request::PROCESSED,  Request::PROCESSING].include?(q.status) && 
      q.shipper.try(:code) == r_bel_params["shipper_company_code"] && 
      q.consignor_company.try(:code) == r_bel_params["consignor_company_code"] && 
      q.consignee_company.try(:code) == r_bel_params["consignee_company_code"] && 
      q.origin_facility.try(:code) == r_bel_params["consignor_facility_code"] && 
      q.destination_facility.try(:code) == r_bel_params["consignee_facility_code"]}.try(:id)
  end
end
