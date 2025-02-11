require 'shipx/consignment_import_helper'

class Integration::PickupRequestsController < Integration::IntegrationsController 
  before_action :authenticate_api_user
  before_action :only => [:create] {|c| c.api_authorize_filter(:execute_pickup_request_manage_apis) }
  #ssl_required :create, :detail, :cancel, :initiated, :received
  
  COPY_ATTRIBUTES             = [:consignor_company_name,:consignor_name, :consignor_email, :consignor_phone, :pickup_request_type, :consignee_company_name,:consignee_name, :consignee_email,:consignee_phone, :number_of_trucks_required, :is_full_load, :ready_for_pickup_at, :weight, :truck_category_id,:weight_measure, :consignment_value, :additional_notes, :external_reference_number, :consignment_value, :consignment_contents_attributes, :volume, :volume_measure]
  
  MAP_ATTRIBUTES              = {request_type: :system_request_type, origin_city: :origin_input, destination_city: :destination_input }

  def create
    req_attr = params[:request]

    raise ActiveRecord::RecordNotFound, "Please provide pickup request xml" if req_attr.blank?

    rqst = Hash.new
    req_attr["origin_city"] = City.get_city_by_alias(req_attr["origin_city"],req_attr["origin_state"]),req_attr["origin_state"] if req_attr["origin_city"].present? && req_attr["origin_state"].present?
    req_attr["origin_city"] = req_attr["origin_city"].join(",") if req_attr["origin_city"].present?
    req_attr["destination_city"] = City.get_city_by_alias(req_attr["destination_city"],req_attr["destination_state"]),req_attr["destination_state"] if req_attr["destination_city"].present? && req_attr["destination_state"].present?
    req_attr["destination_city"] = req_attr["destination_city"].join(",") if req_attr["destination_city"].present?
    req_attr["additional_refs"] = req_attr['additional_refs']  if req_attr['additional_refs'].present?
    req_attr["is_full_load"] = ['y', 'yes', 'true'].include?(req_attr[:is_full_load].to_s.downcase) if req_attr[:is_full_load].to_s.present?

    COPY_ATTRIBUTES.each do |attr|
      rqst[attr] = TranstechHelper.sanitize_xlsx_str(req_attr[attr.try(:to_s)])
    end
    MAP_ATTRIBUTES.each do |k, v|
      rqst[v] = TranstechHelper.sanitize_xlsx_str(req_attr[k.try(:to_s)])
    end

    if current_company.is_a?(Shipper)
      shipper = current_company
      service_provider = get_service_provider(req_attr, shipper)
    else
      service_provider = current_company
      _shipper = ConsignmentImportHelper.get_shipper_company(req_attr, service_provider)
      shipper = (_shipper.try(:holds).blank? ? _shipper : nil)
    end
    raise APIError.new(message: 'Shipper input is blank or invalid!', status: APIError::RecordInvalid) if shipper.blank?

    _consignor_company, _consignor_facility = shipper.get_customer_and_facility_for(req_attr['consignor_company_id'], req_attr['consignor_company_code'], req_attr['consignor_company_name'], req_attr['origin_facility_id'], req_attr['origin_facility_code'], req_attr['origin_facility_name'])
    _consignee_company, _consignee_facility = shipper.get_customer_and_facility_for(req_attr['consignee_company_id'], req_attr['consignee_company_code'], req_attr['consignee_company_name'], req_attr['destination_facility_id'], req_attr['destination_facility_code'], req_attr['destination_facility_name'])   
    consignor_company, consignor_facility = _consignor_company.try(:holds).blank? ? [_consignor_company, _consignor_facility] : nil
    consignee_company, consignee_facility = _consignee_company.try(:holds).blank? ? [_consignee_company, _consignee_facility] : nil
    # if req_attr[:consignor_company_code].present?
    #   _consignor_company = current_company.primary_customers.where(code: req_attr[:consignor_company_code]).first
    # elsif req_attr[:consignor_user_email].present?
    #   _consignor_company  = User.find_by_email(req_attr[:consignor_user_email]).try(:employed_by)
    # else
    #   _consignor_company = nil
    # end
    #consignee_company  =  req_attr[:consignee_company_code].present? ? Company.where(code: req_attr[:consignee_company_code]).first : nil
    # consignee_company_id = current_company.present? && current_company.get_customer_id_for(req_attr[:consignee_company_code], nil, true)
    # _consignee_company  =  consignee_company_id.present? ? Company.where(id: consignee_company_id).first : nil
    # consignor_company = _consignor_company.try(:holds).blank? ? _consignor_company : nil
    # consignee_company = _consignee_company.try(:holds).blank? ? _consignee_company : nil
    if rqst[:pickup_request_type].present? && rqst[:pickup_request_type] == "LR"
      cc = CategoryCode.where(category: "RequestType", name: rqst[:pickup_request_type], company_id: current_company.try(&:id)).last 
      require_pickup_request_only = cc.present? ? cc.require_pickup_request_only? : false
     end

    get_consign_content_attrs(rqst,req_attr,consignor_company,consignee_company,shipper, service_provider, require_pickup_request_only)
    get_other_attributes(rqst,req_attr,consignor_company,consignee_company, consignor_facility, consignee_facility, shipper, service_provider)
    validate_for_create(shipper, service_provider, rqst, req_attr, require_pickup_request_only)
    if rqst[:additional_ref_attributes].present?
      additional_ref_attributes = rqst[:additional_ref_attributes]
      rqst = rqst.except(:additional_ref_attributes)
    end
    quote = Quote.new(rqst)
    if !is_indent?(req_attr)
      Quote.transaction do
        if service_provider.present?
          quote.is_pickup_request = true
          quote.pickup_request_transporter_id = service_provider
          quote.current_user, quote.can_request_create_responses = current_user, false
        end
        quote.save!
      end
    else
      Quote.transaction do
        #quote.skip_unit_validation = true if req_attr[:is_full_load]
        if service_provider.present?
          quote.current_user, quote.can_request_create_responses = current_user, false
          quote.build_response_for_service_provider(service_provider, false)
        end
        quote.save!
        if quote.responses.size == 1 && !quote.requester.procurement_hold? && (quote.requester.should_auto_book_requests.present? || quote.responses.first.try(:service_provider).try(:should_auto_book_requests).present?)
          res = quote.responses.first
          res.compute_rate_and_save
          if res.contract.present? && (res.total_charge.to_f > 0 || res.contract.is_cost_plus_model)
            quote.book(res)
          end
        else
          quote.responses.map(&:compute_rate_offline)
        end
      end
    end

    create_additional_ref(quote, additional_ref_attributes) if additional_ref_attributes.present? && quote.present?

    if quote.val?
      render_response(quote.to_xml(:only=>[:id], :methods => [:reference_number,:external_reference_number,:status,:readable_status], :root=>'request'))
    else
      raise ActiveRecord::RecordNotFound, "Invalid Request"
    end
  end

  private

  def get_service_provider(attrs, shipper)
    if attrs['service_provider_id'].present?
      shipper.vendors.find_by_id(TranstechHelper.sanitize_str(attrs['service_provider_id']))
    elsif attrs['service_provider_code'].present?       
      shipper.vendors.find_by_code(TranstechHelper.sanitize_str(attrs['service_provider_code']))
    elsif attrs['service_provider_name'].present?
      shipper.vendors.find_by_name(TranstechHelper.sanitize_str(attrs['service_provider_name']))
    end
  end

  def get_other_attributes(rqst,req_attr,consignor_company,consignee_company, origin, destination, shipper, service_provider)
    origin_area_attr, delivery_area_attr = origin, destination
    serv_opt_id = get_service_option_id(TranstechHelper.sanitize_str(req_attr['service_option_name']), req_attr[:truck_category].present?, shipper, service_provider)
    pickup_area = "#{req_attr["origin_city"]} [#{req_attr["origin_pin"]}]" if req_attr["origin_city"].present? && req_attr["origin_pin"].present?
    if origin_area_attr.present?
      rqst.merge!(origin_input: origin_area_attr.try(:city_name),
                  origin_facility_id: origin_area_attr.try(:id),
                  pickup_area: "#{origin_area_attr.city} [#{origin_area_attr.pin}]",
                  o_city_id: get_origin_dest_city_id(origin_area_attr.try(:city_name)))
    else
      rqst.merge!(origin_input: req_attr[:origin_city], pickup_area: pickup_area)
    end
    if req_attr[:truck_category].present?
      truck = TruckCategory.find_by_name(TranstechHelper.sanitize_str(req_attr[:truck_category]))
      rqst.merge!(truck_category_id: truck.id) if truck.present?
    end
    if delivery_area_attr.present?
      rqst.merge!(delivery_area: "#{delivery_area_attr.try(:address_line3)} [#{delivery_area_attr.try(:pin)}]",
                  destination_input: delivery_area_attr.try(:city_name), destination_facility_id: delivery_area_attr.try(:id), d_city_id: get_origin_dest_city_id(delivery_area_attr.try(:city_name)))
    else
      rqst.merge!(destination_input: req_attr[:destination_city],delivery_area: "#{req_attr["destination_city"]} [#{req_attr["destination_pin"]}]" ) if req_attr["destination_city"].present? && req_attr["destination_pin"].present?
    end
    if origin_area_attr.present?
      consignor_user = consignor_company.try(:primary_user)
      rqst.merge!(consignor_name: consignor_user.try(:name),
                  consignor_email: consignor_user.try(:email),
                  consignor_phone: consignor_user.try(:mobile_number),
                  pickup_area: "#{origin_area_attr.city} [#{origin_area_attr.pin}]")
    elsif consignor_company.present?
      consignor_user = consignor_company.try(:primary_user)
      rqst.merge!(consignor_name: consignor_user.try(:name), consignor_email: consignor_user.try(:email), consignor_phone: consignor_user.try(:mobile_number))
    elsif req_attr[:consignor_contact_name].present?
      rqst.merge!(consignor_name: req_attr[:consignor_contact_name])
    end

    if consignee_company.present?
      consignee_user = consignee_company.try(:primary_user)
      rqst.merge!(consignee_name: consignee_user.try(:name), consignee_email: consignee_user.try(:email), consignee_phone: consignee_user.try(:mobile_number))
    end

    rqst[:requester_id] = shipper.try(:id)
    rqst[:target_price] = req_attr[:target_price].to_f if req_attr[:target_price].present?
    rqst[:additional_contact_name] = req_attr[:additional_contact_name] if req_attr[:additional_contact_name].present?
    rqst[:additional_email] = req_attr[:additional_email] if req_attr[:additional_email].present?
    rqst[:additional_mobile] = req_attr[:additional_mobile] if req_attr[:additional_mobile].present?

    rqst.merge!(current_user: @current_user,
                service_option_id: serv_opt_id, consignor_company_id: consignor_company.try(:id),
                consignee_company_id: consignee_company.try(:id), is_service_provider_created_request: service_provider.present?)
    rqst.merge!(consignor_user_id: User.find_by_email(req_attr[:consignor_user_email]).try(:id)) if req_attr[:consignor_user_email].present?

    if req_attr['additional_refs'].present?
      data = process_additional_ref_data(req_attr['additional_refs'])
      rqst.merge!(:additional_ref_attributes => {data: data })
    end
  end

  # def get_origin_attrs(consignor_company,facility_code,facility_name)
  #   consignor_company_id = consignor_company.try(:id)
  #   facility_id = Facility.get_facility_id_for(consignor_company_id,  facility_code , facility_name)
  #   raise APIError.new(message: 'Invalid consignor address', status: APIError::RecordInvalid) if  facility_id.blank? and facility_code.present?
  #   facility = Facility.where("id = ?",facility_id).first
  # end

  # def get_dest_attrs(consignee_company,facility_code,facility_name)
  #   consignee_company_id = consignee_company.try(:id)
  #   facility_id = Facility.get_facility_id_for(consignee_company_id,  facility_code , facility_name)
  #   raise APIError.new(message: 'Invalid consignee address', status: APIError::RecordInvalid) if  facility_id.blank? and facility_code.present?
  #   facility = Facility.where("id = ?",facility_id).first
  # end

  def validate_for_create(shipper, service_provider, rqst, params, require_pickup_request_only=false)
    errors = []

    if service_provider.blank? && [params[:service_provider_id], params[:service_provider_name], params[:service_provider_code]].detect(&:present?).present?
      errors << 'Service Provider company input is invalid!'
    end

    if rqst[:service_option_id].blank?
      errors << 'Service Option input is invalid!'
    end

    if rqst[:consignor_company_id].blank? && rqst[:origin_facility_id].blank? && (rqst[:origin_input].blank? || rqst[:pickup_area].blank?)
      errors << 'Origin city and pin must be entered'
    end
    if require_pickup_request_only == false
      if rqst[:consignee_company_id].blank? && rqst[:destination_facility_id].blank? && (rqst[:destination_input].blank? || rqst[:delivery_area].blank?)
        errors << 'Delivery city and pin must be entered'
      end
    end
    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  end 

  def get_service_option_id(code, is_full_load, shipper, service_provider)
    if service_provider.present?
      _id = ConsignmentImportHelper.get_service_option_id(code, is_full_load, service_provider)
    else
      _id = shipper.subscribed_service_option_list.detect{|ps| ps.first.match(Regexp.new(TranstechHelper.sanitize_str(code).to_s.strip.gsub(/\s+/, "\\s+"), true))}.try(:[], 1)
    end
    _id.present? ? ProvidedServiceOption.find(_id).try(:service_option_id) : nil
  end

  # def get_dest_or_origin_attrs(input)
  #   return nil unless input.present?
  #   Facility.where("code = ?",input).first
  # end

  def get_origin_dest_city_id(city)
    City.where("name = ?",city).first.try(:id)
  end

  def is_indent?(params)
    ['y', 'yes', 'true'].include?(params[:is_indent].to_s.downcase)
  end

  # def get_requester_id(code)
  #   return nil unless code.present?
  #   current_company.primary_customers.where(code: code).first.try(:id)
  # end

  # def get_product(id, current_company, name, consignor_c_id, consignee_c_id, shipper_id)
  #   product_name = name.to_s.strip.downcase
  #   companies = Company.where(id: [consignor_c_id,consignee_c_id ,shipper_id]).uniq.compact
  #   product = Product.find_product(companies, product_name).presence ||
  #               Product.find_product([current_company, Company.transtech], product_name)
  #   product
  # end

  def get_consign_content_attrs(rqst,req_attr,consignor_company,consignee_company,shipper_company, service_provider=nil, require_pickup_request_only= false)
    return rqst[:consignment_contents_attributes] = {} if require_pickup_request_only == true 
    
    n = 0
    rqst[:consignment_contents_attributes] = Hash.new
    consignment_content = [req_attr[:consignment_contents_attributes][:consignment_content]].flatten.compact
    consignment_content.each do |content|
      #product = Product.get_product_wrt_consignor_consignee(nil, current_company.try(:id), TranstechHelper.sanitize_xlsx_str(content['product_name']), consignor_company.try(:id), consignee_company.try(:id))
      product = ConsignmentImportHelper.get_product(shipper_company.try(:id), TranstechHelper.sanitize_xlsx_str(content['product_name']),consignor_company.try(:id), consignee_company.try(:id), (service_provider.presence || current_company).try(:id))

      raise APIError.new(message: 'Could not determine product with the input provided', status: APIError::RecordInvalid) if product.blank?
      product_name = content['product_display_name'].present? ? content['product_display_name'] : content['product_name']
      skip_unit_validation = true if req_attr[:is_full_load]
      rqst[:consignment_contents_attributes]["#{n}"] = Hash.new
      rqst[:consignment_contents_attributes]["#{n}"] = {"description" => product_name,
                                                        "product_id" => product.try(:id),
                                                        "units" => content['units'],
                                                        "skip_unit_validation" => skip_unit_validation,
                                                        "inventory_reference" => content['inventory_reference'],
                                                        "unit_type" => content['unit_type'].present? ? content['unit_type'] : product.try(:unit_type),
                                                        "length" => content['length'].to_i.zero? ? product.try(:length) : content['length'].to_f,
                                                        "width" => content['width'].to_i.zero? ? product.try(:width) : content['width'].to_f,
                                                        "height" => content['height'].to_i.zero? ? product.try(:height) : content['height'].to_f,
                                                        "dimensional_uom" => content['dimensional_uom'].blank? ? product.try(:uom) : content['dimensional_uom']
                                                      }
      n = n + 1      
    end
  end

  def create_additional_ref(req, attrs)
     data = attrs[:data]
     additional_ref = req.additional_ref
     additional_ref = req.build_additional_ref_for_company unless additional_ref.present?
     additional_ref.current_user_id = @current_user.try(:id)
     additional_ref.data = data
     additional_ref.save!
  end

  def process_additional_ref_data(attrs)
    new_hash = {}
    attrs.map do |k,v|
      v = v.is_a?(Array) && v.count > 1 ? v.first : v
      new_hash[k] = v
    end
    new_hash
  end
end
