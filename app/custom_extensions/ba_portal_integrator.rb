class BaPortalIntegrator
  attr_accessor :ba_portal_attributes

  def ba_portal_attributes
    return @ba_portal_attributes if @ba_portal_attributes
    begin
      _params = YAML.load_file('app/custom_extensions/ba_portal_attributes.yml')
    rescue 
      puts("########## Unable to load BA Portal integration config")
      Rails.logger.info("########## Unable to load BA Portal integration config")
      _params = Hash.new
    end
    @ba_portal_attributes = _params
  end

  def translate_company_request(r_ba_portal_params)
    return r_ba_portal_params if r_ba_portal_params.blank? || r_ba_portal_params[:params].blank?
    ba_portal_params = r_ba_portal_params[:params]
    ba_portal_params = ba_portal_params["_json"] if ba_portal_params.try(:[], "_json").present?
    Rails.logger.info("BA Portal Master: Passed Params --> #{ba_portal_params}")
    #content = "BA Portal Request: <br/> #{JSON.pretty_generate(JSON.parse(r_ba_portal_params[:params].to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    #NotificationMailer.send_later(:mail_with_attachments, Company.find(2), ["sirajuddin@shipx.in", "OMBASE.BHAGWAT@mahindra.com"], "BA Portal - Request", content, [])
    ba_portal_params = ba_portal_params.is_a?(Array) ? ba_portal_params : [ba_portal_params]
    params = []
    if ba_portal_params.try(:first).try(:[],"EVENT") == "BLK"
      attrs = {company: {facilities_attributes: [] }}    
      facility = ""
      company = ""
      _index = 0
      ba_portal_params.each do |s_params|
        if s_params["GRP_BP"] == "Z003"
          facility = Facility.find_by_code(s_params["VEN_CODE"])
          attrs[:company][:facilities_attributes][_index] = facility.attributes
          attrs[:company][:facilities_attributes][_index][:users_attributes] = []
          attrs[:company][:facilities_attributes][_index][:holds_list] = {hold: {hold_type: "Commercial Hold", hold_state: s_params["VENDOR_BLOCK"] == 'B'}}
          _index += 1
        elsif s_params["GRP_BP"] == "Z001"
          company = Company.find_by_code(s_params["VEN_CODE"])
          attrs[:company].merge!(company.attributes)
          attrs[:company][:holds_list] = {hold: {hold_type: "Commercial Hold", hold_state: s_params["VENDOR_BLOCK"] == 'B'}}
        end
      end
      if attrs[:company]["id"].blank?
        company = company.presence || facility.try(:company)
        attrs[:company].merge!(company.attributes) if company.present?
      end
      if attrs[:company][:facilities_attributes].count == 0
        facility = facility.presence || company.try(:primary_facility)
        attrs[:company][:facilities_attributes][0] = facility.attributes if facility.present?
        attrs[:company][:facilities_attributes][0][:users_attributes] = []
      end
      params << attrs[:company]
    else
      ba_portal_master = ba_portal_attributes[:ba_portal]
      ba_portal_params.each do |s_params|
        attrs = {type: "ServiceProvider", facilities_attributes: [{users_attributes: []}]}
        s_params.each do |k, v|
          ba_portal_master[:company].each do |sap_key, shipx_key| 
            attrs[shipx_key] = get_value_for_company(v, shipx_key, attrs) if sap_key == k.to_s.to_sym
          end
          ba_portal_master[:facilities_attributes].each do |sap_key, shipx_key|
            attrs[:facilities_attributes].first[shipx_key] = get_value_for_company(v, shipx_key, attrs[:facilities_attributes].first) if sap_key == k.to_s.to_sym
          end
          ba_portal_master[:users_attributes].each do |sap_key, shipx_key|
            if sap_key == k.to_s.to_sym
              list_value = v.is_a?(Array) ? v : [v]
              list_value.each_with_index do |value, index|
                attrs[:facilities_attributes].first[:users_attributes][index] = {name: "N/A ", mobile_number: "9999999999"} unless attrs[:facilities_attributes].first[:users_attributes][index].is_a?(Hash)
                if value.present?
                  shipx_key.each do |sa_key, sh_key|
                    attrs[:facilities_attributes].first[:users_attributes][index][sh_key] = value.present? && value[sa_key].presence || "N/A"
                  end
                end
              end
            end
          end
        end
        facility = Facility.find_by_code(s_params[:VEN_CODE])
        if facility.present?
          attrs[:facilities_attributes].first[:id] = facility.try(:id)
          attrs[:id] = facility.company_id
          attrs[:facilities_attributes].first[:users_attributes].each_with_index do |user, index|
            user_name = user[:name]
            email = user[:email]
            number = user[:mobile_number]
            user = facility.users.where("mobile_number = ? OR email = ?", number, email).try(:last)
            attrs[:facilities_attributes].first[:users_attributes][index][:id] = user.id if user.present?
          end
        end
        attrs[:facilities_attributes].first[:state] = ba_portal_attributes[:region_master].try(:[], s_params["REGIO"].to_s.rjust(2, '0').to_sym).try(:[], :state)
        attrs[:facilities_attributes].first[:is_invoice_facility] = true
        attrs[:facilities_attributes].first[:is_ship_from_address] = true
        attrs[:facilities_attributes].first[:is_ship_to_address] = true
        params << attrs
      end
    end
    Rails.logger.info("BA Portal Master: Modified Params --> #{params}")
    r_ba_portal_params[:params][:reprocessable] = "true"
    r_ba_portal_params[:params][:company] = params.size == 1 ? params.first : params
  end

  def translate_company_response(param)
    ba_portal_params = param[:original_params]
    ba_portal_params = ba_portal_params["_json"] if ba_portal_params.try(:[], "_json").present?
    ba_portal_params = ba_portal_params.is_a?(Array) ? ba_portal_params : [ba_portal_params]
    if ba_portal_params.try(:first).try(:[],"EVENT") == "BLK"
      attrs = []
      ba_portal_params.each do |s_params|
        _attrs = get_response_for(param)
        _attrs["VEN_CODE"] = s_params["VEN_CODE"]
        _attrs["SHIPX_ID"] = s_params["GRP_BP"] == "Z001" ? Company.find_by_code(s_params["VEN_CODE"]).try(:id) : Facility.find_by_code(s_params["VEN_CODE"]).try(:id)
        attrs << _attrs
      end
    else
      attrs = get_response_for(param)
      return attrs if attrs.blank?
      attrs["VEN_CODE"] = param[:original_params].is_a?(Hash) ? 
        (param[:original_params]["_json"].present? ? param[:original_params]["_json"].map{ |r| r["VEN_CODE"]}.try(:uniq).try(:join, ',') : param[:original_params].try(:[], "VEN_CODE")) :
        param[:original_params].map{ |r| r["VEN_CODE"]}.try(:join, ',')
      attrs["SHIPX_ID"] = JSON.parse(param[:response_body]).to_h.try(:[], "company").try(:[], "facilities").try(:first).try(:[], "id") if JSON.parse(param[:response_body]).to_h.try(:[], "company").present?
      if attrs["SHIPX_ID"].present?
        company_id = JSON.parse(param[:response_body]).to_h.try(:[], "company").try(:[], "id")
        Company.find_by_id(company_id).update_attributes(state: "active")
        CompanyRelationship.where(vendor_id: company_id).last.dup.update_attributes(customer_id: 6600) if CompanyRelationship.where(vendor_id: company_id, customer_id: 6600).blank?
      end
    end
    content = ["BA Portal Request: <br/> #{JSON.pretty_generate(JSON.parse(param[:original_params].to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"]
    content << "<br/> Response: <br/> #{JSON.pretty_generate(JSON.parse(attrs.to_json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    mail_ids = ["mllproduct-it@emailmahindralogistics.com"]
    users = User.where(email: mail_ids)
    valid_emails = (mail_ids - users.map(&:email)) + users.select{|u| !u.is_disabled? && u.notify_by_email}.map(&:email)

    if SidekiqWorker.is_worker_active?(SendCustomNotificationEmailWorker)
      # Log for Sidekiq execution
      Rails.logger.info("custom-extension-ba_notifier sidekiq---SendCustomNotificationEmailWorker---")
      
      # Enqueue job with Sidekiq
      SendCustomNotificationEmailWorker.perform_async(
        "Company",
        2, 
        valid_emails, 
        "BA Portal - Request & Response", 
        content.join('<br/>')
      )

    else
      # Log for Delayed Job execution
      Rails.logger.info("custom-extension-ba_notifier---delayed-job---")
      
      # Enqueue job with Delayed Job
      CustomNotificationMailer.send_later_with_options(
        {queue: 'custom_mail'}, 
        :mail_with_attachments, 
        Company.find(2), 
        valid_emails, 
        "BA Portal - Request & Response", 
        content.join('<br/>').html_safe, 
        []
      )
    end

# Set the response body in the params, regardless of the background job choice
param[:response_body] = attrs.to_json

  end

  private

  def get_value_for_company(value, shipx_key, attrs={})
    return (attrs[shipx_key] + (value.present? ? "_" : "") + value)  if attrs[shipx_key].present? && shipx_key == :name
    return value.to_s == "true" ? "Credit Hold" : "" if shipx_key == :hold_type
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

