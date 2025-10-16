class SapIntegrator
  attr_accessor :sap_attributes

  def sap_attributes
    return @sap_attributes if @sap_attributes
    begin
      _params = YAML.load_file('app/custom_extensions/sap_attributes.yml')
    rescue 
      puts("########## Unable to load sap integration config")
      Rails.logger.info("########## Unable to load sap integration config")
      _params = Hash.new
    end
    @sap_attributes = _params
  end

  def translate_internal_order_request(r_sap_params)
    return r_sap_params if r_sap_params.blank? || r_sap_params[:params].try(:[], :Record).blank?
    sap_params = r_sap_params[:params].try(:[], :Record)
    Rails.logger.info("SAP IO: Passed Params --> #{sap_params}")
    #content = "IO Request: <br/> #{JSON.pretty_generate(JSON.parse(r_sap_params[:params].to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    #NotificationMailer.send_later(:mail_with_attachments, Company.find(2), ["sirajuddin@shipx.in", "OMBASE.BHAGWAT@mahindra.com"], "SAP Internal Order - Request", content, [])
    sap_params = sap_params.is_a?(Array) ? sap_params : [sap_params]
    params = []
    sap_params.each do |s_params|
      attrs = {}
      s_params.each do |k, v|
        Rails.logger.info("translate_internal_order_request 1 --> #{s_params}")
        Rails.logger.info("translate_internal_order_request 2 --> #{sap_attributes}")
        sap_attributes[:internal_order].each do |sap_key, shipx_key|
          attrs[shipx_key] = get_value_for_internal_order(v, shipx_key) if sap_key == k.to_s.to_sym
        end
      end
      attrs[:start_date] = (Date.today - 10.years).beginning_of_year if attrs[:start_date].blank?
      attrs[:end_date] = (Date.today + 10.years).end_of_year  if attrs[:end_date].blank?
      facility = Facility.find_by_code(attrs[:invoice_facility_code])
      attrs[:invoice_facility_id] =facility.id.to_s if facility.present?
      attrs[:invoice_facility_name] = facility.try(:name) if facility.present?
      attrs[:invoice_facility_state] = facility.try(:state) if facility.present?
      attrs[:customer_id], attrs[:customer_code], attrs[:customer_name] = facility.present? ? [facility.company.id.to_s, facility.try(:company).try(:code), facility.try(:company).try(:name)] : []
      attrs[:holds_list] = attrs[:status] == "open" ? {hold: {hold_type: "Commercial Hold", hold_state: false}} : {hold: {hold_type: "Commercial Hold", hold_state: true}}
      params << attrs
    end
    Rails.logger.info("SAP Internal Order: Modified Params --> #{params}")
    r_sap_params[:params].delete("Record")
    r_sap_params[:params][:reprocessable] = "true"
    r_sap_params[:params][:internal_orders] = params.size == 1 ? params.first : params
  end

  def translate_internal_order_response(param)
    return if param[:original_params].try(:[], "Record").blank?
    attrs = get_response_for(param)
    return attrs if attrs.blank?
    attrs["INTRNL_ORDR"] = param[:original_params].try(:[], "Record").try(:[], "INTRNL_ORDR").try(:to_s)
    content = ["IO Request: <br/> #{JSON.pretty_generate(JSON.parse(param[:original_params].to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"]
    content << "<br/> IO Response: <br/> #{JSON.pretty_generate(JSON.parse({"Records": attrs}.to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    mail_ids = ["#{ENV['MLLIT_EMAIL']}"]
    users = User.where(email: mail_ids)
    valid_emails = (mail_ids - users.map(&:email)) + users.select{|u| !u.is_disabled? && u.notify_by_email}.map(&:email)
    if SidekiqWorker.is_worker_active?(SendCustomNotificationEmailWorker)
      Rails.logger.info("custom-extension-sap_integrator sidekiq---SendCustomNotificationEmailWorker---")
    
      SendCustomNotificationEmailWorker.perform_async(
        "Company",                              # Class name as string
        2,                                      # Company ID
        valid_emails,                           # Recipient emails
        "SAP Internal Order -Request & Response", # Subject
        content.join('<br/>'),                  # Body (HTML content as string)
        []                                      # Attachments (empty)
      )
    else
      Rails.logger.info("custom-extension-ba_notifier---delayed-job---")
    
      CustomNotificationMailer.send_later_with_options(
        { queue: 'custom_mail' },
        :mail_with_attachments,
        Company.find(2),
        valid_emails,
        "SAP Internal Order -Request & Response",
        content.join('<br/>').html_safe,
        []
      )
    end
    
    param[:response_body] = {"Records": attrs}.to_json
  end

  def translate_company_request(r_sap_params)
    return r_sap_params if r_sap_params.blank? || r_sap_params[:params].try(:[], :Record).blank?
    sap_params = r_sap_params[:params].try(:[], :Record)
    Rails.logger.info("SAP Customer Master: Passed Params --> #{sap_params}")
    #content = "Customer Master Request: <br/> #{JSON.pretty_generate(JSON.parse(r_sap_params[:params].to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    #NotificationMailer.send_later(:mail_with_attachments, Company.find(2), ["sirajuddin@shipx.in", "OMBASE.BHAGWAT@mahindra.com"], "SAP Customer Master - Request", content, [])
    sap_params = sap_params.is_a?(Array) ? sap_params : [sap_params]
    params = []
    customer_master = sap_attributes[:customer_master]
    sap_params.each do |s_params|
      attrs = { facilities_attributes: [ {users_attributes: [{name: "N/A"}] } ] }
      company = Company.find_by_code(s_params[:GRP_KEY])
      id = company.try(:id)
      attrs[:id] = id if id.present?
      s_params.each do |k, v|
        customer_master[:company].each do |sap_key, shipx_key|  
          if id.blank? || (k != "NAME" && k != "NAME_2")
            attrs[shipx_key] = get_value_for_company(v, shipx_key, attrs) if sap_key == k.to_s.to_sym
          end
        end
        customer_master[:facilities_attributes].each do |sap_key, shipx_key|
          attrs[:facilities_attributes].first[shipx_key] = get_value_for_company(v, shipx_key, attrs[:facilities_attributes].first) if sap_key == k.to_s.to_sym
        end
        customer_master[:users_attributes].each do |sap_key, shipx_key|
          attrs[:facilities_attributes].first[:users_attributes].first[shipx_key] = get_value_for_company(v, shipx_key) if sap_key == k.to_s.to_sym
        end
      end
     # attrs[:id] = Company.find_by_code(attrs[:code]) if sap_params.first["EVENT"] == "CHG"
      attrs[:facilities_attributes].first[:state] = sap_attributes[:region_master].try(:[], sap_params.first["REGION"].to_s.rjust(2, '0').to_sym).try(:[], :state)
      attrs[:facilities_attributes].first["holds_list"] = s_params["CUST_BLK"].try(:downcase) == "x" ? {hold: {hold_type: "Commercial Hold", hold_state: true}} : {hold: {hold_type: "Commercial Hold", hold_state: false}}
      #attrs[:facilities_attributes].first["holds_list"] = {hold: {hold_type: "Commercial Hold", hold_state: true}}
      attrs[:facilities_attributes].first["is_invoice_facility"] = true
      attrs[:facilities_attributes].first["is_ship_from_address"] = true
      attrs[:facilities_attributes].first["is_ship_to_address"] = true
      attrs[:facilities_attributes].first["is_invoice_facility"] = true
      attrs[:facilities_attributes].first["is_product_invoice_required_for_consignments"] = true
      attrs[:facilities_attributes].first["is_consignment_value_required_for_consignments"] = true
      attrs[:type] = "Shipper"
      attrs[:consignor_address_type] = company.present? ? company.try(:consignor_address_type) : "F"
      attrs[:consignee_address_type] = company.present? ? company.try(:consignee_address_type) : "F"
      #attrs[:revenue_provision_required] = true
      attrs[:facilities_attributes].first[:users_attributes].first["mobile_number"] = s_params["MOB_NO"] if attrs[:facilities_attributes].first[:users_attributes].first["mobile_number"].blank?
      attrs[:facilities_attributes].first[:users_attributes].first["mobile_number"] = "9999999999" if attrs[:facilities_attributes].first[:users_attributes].first["mobile_number"].blank? && attrs[:facilities_attributes].first[:users_attributes].first["email"].blank?
      facility = Facility.find_by_code(s_params[:CUST_CODE])
      if facility.present?
        attrs[:facilities_attributes].first["id"] = facility.try(:id)
        attrs[:facilities_attributes].first["is_invoice_facility"] = facility.try(:is_invoice_facility)
        attrs[:facilities_attributes].first["is_ship_from_address"] = facility.try(:is_ship_from_address)
        attrs[:facilities_attributes].first["is_ship_to_address"] = facility.try(:is_ship_to_address)
        attrs[:facilities_attributes].first["is_invoice_facility"] = facility.try(:is_invoice_facility)
        attrs[:facilities_attributes].first["is_product_invoice_required_for_consignments"] = facility.try(:is_product_invoice_required_for_consignments)
        attrs[:facilities_attributes].first["is_consignment_value_required_for_consignments"] = facility.try(:is_consignment_value_required_for_consignments)
        attrs[:facilities_attributes].first[:users_attributes].each_with_index do |user, index|
          user_name = user["name"]
          email = user["email"]
          number = user["mobile_number"]
          user = facility.users.where("mobile_number = ? OR email = ?", number, email).try(:last)
          attrs[:facilities_attributes].first[:users_attributes][index][:id] = user.id if user.present?
        end
      end
      params << attrs
      Rails.logger.info("SAP Attrss : #{attrs}")
    end
    Rails.logger.info("SAP Customer Master: Modified Params --> #{params}")
    r_sap_params[:params][:reprocessable] = true
    r_sap_params[:params][:company] = params.size == 1 ? params.first : params
  end

  def translate_company_response(param)
    return if param[:original_params].try(:[], "Record").blank?
    attrs = get_response_for(param)
    return attrs if attrs.blank?
    attrs["CUST_CODE"] = param[:original_params].try(:[], "Record").try(:[], "CUST_CODE").to_s
    content = ["Customer Master Request: <br/> #{JSON.pretty_generate(JSON.parse(param[:original_params].to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"]
    content << "<br/> Response: <br/> #{JSON.pretty_generate(JSON.parse(attrs.to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    mail_ids = ["#{ENV['MLLIT_EMAIL']}"]
    users = User.where(email: mail_ids)
    valid_emails = (mail_ids - users.map(&:email)) + users.select{|u| !u.is_disabled? && u.notify_by_email}.map(&:email)
    subject = "SAP Customer Master - Response"
    body = content.join('<br/>') # Do not use `.html_safe` here for Sidekiq
    
    if SidekiqWorker.is_worker_active?(SendCustomNotificationEmailWorker)
      Rails.logger.info("custom-extension-sap_integrator sidekiq---SendCustomNotificationEmailWorker---")
    
      SendCustomNotificationEmailWorker.perform_async(
        "Company",          # Object class name as string
        2,                  # Object ID (Company ID)
        valid_emails,       # Email recipients
        subject,            # Email subject
        body,               # Email body (plain string)
        []                  # Attachments (empty array)
      )
    else
      Rails.logger.info("custom-extension-ba_notifier---delayed-job---")
    
      CustomNotificationMailer.send_later_with_options(
        { queue: 'custom_mail' },
        :mail_with_attachments,
        Company.find(2),
        valid_emails,
        subject,
        body.html_safe,     # Only here use `.html_safe` if needed for rendering
        []
      )
    end
    
    param[:response_body] = attrs.to_json
  end

  private

  # def get_value_for_internal_order(value, shipx_key)
  #   Rails.logger.info("inside get_value_for_internal_order 1: #{value}, #{shipx_key}")
  #   Rails.logger.error("get_value_for_internal_order 2 shipx_key=#{shipx_key.inspect}, value=#{value.inspect} (#{value.class})")
  #   return "2" if shipx_key == :vendor_id
  #   return "Transportaion" if shipx_key == :service_category_name
  #   return (value.to_s.include?("REL") ? "open" : "closed") if shipx_key == :status
  #   return {"AIR" => "HNS-Air", "FTL" => "FTL", "PTL" => "PTL-RAIL", "RAIL" => "RAIL", "Surface Exprs" => "Express-Surface", "Dedicated" => "FTL"}[value.to_s].presence || "FTL" if shipx_key == :provided_service_name
  #   return value.to_a.map{|v| v["DELIVERY_ADDRESS"].presence || ''}.flatten.join(',') if shipx_key == :delivery_address
  #   return value.to_s #We may be have some logic to update because they wont pass excatly our data field or may eb default value should be handle
  # end

  def get_value_for_internal_order(value, shipx_key)
    Rails.logger.info("get_value_for_internal_order START shipx_key=#{shipx_key&.inspect}, value=#{value&.inspect} (#{value&.class})")

    case shipx_key
    when :vendor_id
      Rails.logger.debug("Returning fixed vendor_id value: '2'")
      return "2"

    when :service_category_name
      Rails.logger.debug("Returning fixed service_category_name value: 'Transportaion'")
      return "Transportaion"

    when :status
      result = value.to_s.include?("REL") ? "open" : "closed"
      Rails.logger.debug("Derived status=#{result} from value=#{value}")
      return result

    when :provided_service_name
      Rails.logger.debug("Handling provided_service_name mapping for value=#{value&.inspect}")

      val =
        case value
        when Array
          Rails.logger.debug("Value is Array: taking first element #{value&.first&.inspect}")
          value.first
        when Hash
          Rails.logger.debug("Value is Hash: taking first value #{value&.values&.first.inspect}")
          value.values.first
        else
          Rails.logger.debug("Value is scalar: using as-is #{value.inspect}")
          value
        end

      mapping = {
        "AIR" => "HNS-Air",
        "FTL" => "FTL",
        "PTL" => "PTL-RAIL",
        "RAIL" => "RAIL",
        "Surface Exprs" => "Express-Surface",
        "Dedicated" => "FTL"
      }

      mapped_value = mapping[val.to_s]
      Rails.logger.debug("Mapped provided_service_name=#{mapped_value&.inspect} for val=#{val&.inspect}")
      return mapped_value.presence || "FTL"

    when :delivery_address
      Rails.logger.debug("Handling delivery_address for value=#{value.inspect}")
      result = Array(value).map do |v|
        if v.is_a?(Hash)
          v["DELIVERY_ADDRESS"].presence || ''
        else
          v.to_s
        end
      end.join(',')
      Rails.logger.debug("Final delivery_address=#{result&.inspect}")
      return result

    else
      Rails.logger.debug("Default return: converting value to string")
      return value.to_s
    end
  end

  def get_value_for_company(value, shipx_key, attrs={})
    return (attrs[shipx_key] + (value.present? ? "_" : "") + value)  if attrs[shipx_key].present? && shipx_key == :name
    if shipx_key == :hold_type
      return value.to_s == "X" ? "Customer Not in Use" : attrs[:id].present? ? Company.find_by_id(attrs[:id]).holds.delete_all && '' : ''
    end
    return value.to_s #We may be have some logic to update because they wont pass excatly our data field or may eb default value should be handle
  end

  def get_response_for(params)
    res_params = {}
    return res_params if params.blank?
    exceptiom_msg = get_exception_message(params)
    res_params["MSG_SNO"] = rand 10
    res_params["MSG_TYP"] = exceptiom_msg.present? ? "E" : "S"
    res_params["MESSAGE"] = exceptiom_msg.presence || "Success"
    res_params
  end

  def get_exception_message(params)
    return "" if params.blank? || params[:response_body].blank?
    JSON.parse(params[:response_body]).try(:[], "exception").try(:[], "message").to_s
  end
end