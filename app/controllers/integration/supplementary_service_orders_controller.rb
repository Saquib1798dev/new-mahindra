class Integration::SupplementaryServiceOrdersController < Integration::IntegrationsController
  
  before_filter :authenticate_api_user
  before_filter :validate_company, only: [:list, :create] 
  before_filter :only => [:create] {|c| c.api_authorize_filter(:execute_service_order_manage_apis) }
  before_filter :only => [:list ] {|c| c.api_authorize_filter([:execute_service_order_manage_apis, :execute_service_order_view_apis]) }

  CREATE_ROOT_NODE_NAME = :supplementary_service_order
  
  def create
    raise APIError.new(message:"Parameters to create SO missing. Please pass valid parameters with root as supplementary_service_order.", status: APIError::RecordInvalid) if params.blank? || params[CREATE_ROOT_NODE_NAME].blank?
    params[CREATE_ROOT_NODE_NAME]['company_id'] = current_company.shipx_customer.id
    params[CREATE_ROOT_NODE_NAME]['service_provider_id'] = get_service_provider_id(params[CREATE_ROOT_NODE_NAME], current_company)
    params[CREATE_ROOT_NODE_NAME]['customer_id'] = get_customer_id(params[CREATE_ROOT_NODE_NAME], current_company)
    params[CREATE_ROOT_NODE_NAME]['provided_service_option_id'] = get_provided_service_option_id(params[CREATE_ROOT_NODE_NAME], current_company)
    params[CREATE_ROOT_NODE_NAME]['facility_id'] = get_facility_id(params[CREATE_ROOT_NODE_NAME], current_company)
    params[CREATE_ROOT_NODE_NAME]['executed_facility_id'] = get_facility_id(params[CREATE_ROOT_NODE_NAME], current_company, 'executed_')
    _customer_company = Company.find_by_id(params[CREATE_ROOT_NODE_NAME]['customer_id']) if params[CREATE_ROOT_NODE_NAME].present? && params[CREATE_ROOT_NODE_NAME]['customer_id'].present?
    _customer_company = current_company if _customer_company.blank?
    params[CREATE_ROOT_NODE_NAME]['customer_facility_id'] = get_facility_id(params[CREATE_ROOT_NODE_NAME], _customer_company, 'customer_') if params[CREATE_ROOT_NODE_NAME].present? && (params[CREATE_ROOT_NODE_NAME]['customer_facility_code'].present? || params[CREATE_ROOT_NODE_NAME]['customer-facility-code'].present? || params[CREATE_ROOT_NODE_NAME]['customer_facility_id'].present? || params[CREATE_ROOT_NODE_NAME]['customer-facility-id'].present?)
    params[CREATE_ROOT_NODE_NAME]['provided_for_type'],params[CREATE_ROOT_NODE_NAME]['provided_for_id'] = get_provided_for_id(params[CREATE_ROOT_NODE_NAME], current_company)
    params[CREATE_ROOT_NODE_NAME]['requested_completion_date'] = params[CREATE_ROOT_NODE_NAME].present? && params[CREATE_ROOT_NODE_NAME]['requested_completion_date'].present? ? convert_value(params[CREATE_ROOT_NODE_NAME]['requested_completion_date'], :datetime).presence || Time.now : Time.now
    #for effective/applicable dates incase they are mandatory for the provided service option
    pso = ProvidedServiceOption.find_by_id(params[CREATE_ROOT_NODE_NAME]['provided_service_option_id']) if params[CREATE_ROOT_NODE_NAME].present? && params[CREATE_ROOT_NODE_NAME]['provided_service_option_id'].present?
    if pso.present? && pso.applicable_date_mandatory && (pso.service_category_name == "Generic Supplementary" || pso.service_category_name == "Vehicle Supplementary")
      params[CREATE_ROOT_NODE_NAME]['applicable_start_date'] = convert_value(params[CREATE_ROOT_NODE_NAME]['effective_start_date'], :datetime) if params[CREATE_ROOT_NODE_NAME].present? && params[CREATE_ROOT_NODE_NAME]['effective_start_date'].present? 
      params[CREATE_ROOT_NODE_NAME]['applicable_end_date'] =  convert_value(params[CREATE_ROOT_NODE_NAME]['effective_end_date'], :datetime) if params[CREATE_ROOT_NODE_NAME].present? && params[CREATE_ROOT_NODE_NAME]['effective_end_date'].present?
    end
    raise APIError.new(message: "Cannot create supplementary service order for the credit/debit note Service #{pso&.provided_service&.service&.name}.", status: APIError::RecordInvalid) if pso.present? && pso.provided_service&.is_credit_debit_note_service
    supplementary_service_order_params = params[CREATE_ROOT_NODE_NAME]
    @supplementary_service_order = SupplementaryServiceOrder.new
    @supplementary_service_order.attributes =  supplementary_service_order_params.reject{|k,v| !@supplementary_service_order.attributes.keys.member?(k.to_s) }
    @supplementary_service_order.created_through = "Through API" 
    @supplementary_service_order.is_completed = params[CREATE_ROOT_NODE_NAME]['is_completed'].present? && (["y", "yes"].include?(params[CREATE_ROOT_NODE_NAME]['is_completed'].to_s.try(:downcase)) || params[CREATE_ROOT_NODE_NAME]['is_completed'] == true) ? true : false
    @supplementary_service_order.supplementary_service_order_lines_attributes = build_supplementary_service_order_lines(params[CREATE_ROOT_NODE_NAME], current_company)
    
    if @supplementary_service_order.save!
      respond_to do |format|
        format.xml { render xml: @supplementary_service_order.to_xml(only: [:id], root: CREATE_ROOT_NODE_NAME)}
        format.json {render json: @supplementary_service_order.to_json(only: [:id], root: CREATE_ROOT_NODE_NAME)}
      end
    else 
      raise APIError.new(message: "Unable to create supplementary service order. #{@supplementary_service_order.errors&.full_messages.to_s}", status: APIError::RecordInvalid)
    end
  end

  def list
    # Responds error if number of requested numbers are more than 25
    if params[CREATE_ROOT_NODE_NAME].present? && params[CREATE_ROOT_NODE_NAME][:number].kind_of?(Array) && params[CREATE_ROOT_NODE_NAME][:number].uniq.size > 25
      raise APIError.new(message: "Too many ids requested. Please request for less or equal to 25 ids", status: APIError::RecordInvalid, code: "API00052")
    end 

    service_provider_company_code = params[CREATE_ROOT_NODE_NAME]['service-provider-company-code'].presence || params[CREATE_ROOT_NODE_NAME][:service_provider_company_code].presence if params[CREATE_ROOT_NODE_NAME].present?
    customer_company_code = params[CREATE_ROOT_NODE_NAME]['customer-company-code'].presence || params[CREATE_ROOT_NODE_NAME][:customer_company_code].presence if params[CREATE_ROOT_NODE_NAME].present?
    service_provider_id = params[CREATE_ROOT_NODE_NAME]['service-provider-id'].presence || params[CREATE_ROOT_NODE_NAME][:service_provider_id].presence if params[CREATE_ROOT_NODE_NAME].present?
    customer_id = params[CREATE_ROOT_NODE_NAME]['customer-id'].presence || params[CREATE_ROOT_NODE_NAME][:customer_id].presence if params[CREATE_ROOT_NODE_NAME].present?

    sp, customer = nil, nil

    company = current_company.shipx_customer

    if service_provider_company_code.present? || service_provider_id.present?
      service_provider_id = service_provider_id.to_i if service_provider_id.present?
      sp = company.vendor_companies_for(service_provider_id, service_provider_company_code, "")
      raise APIError.new(message: "Unable to find Service Provider/Vendor", status: APIError::RecordInvalid, code: "API00015") unless sp.present?
      sp = sp.try(:first)
    end

    if customer_company_code.present? || customer_id.present?
      _customer_id = customer_id.to_i if customer_id.present?
      customer = company.customer_companies_for(_customer_id, customer_company_code, "")
      raise APIError.new(message: "Unable to find Customer", status: APIError::RecordInvalid, code: "API00015") unless customer.present?
      customer = customer.try(:first)
    end
 
    if @customer.present?
      customer = current_company  
    elsif @service_provider.present?
      sp = current_company
    end

    can_show_events = can_show_events_for_list(params)
    service_orders = get_sos_list(params, company, sp, customer, can_show_events)
    from_last_event_at, to_last_event_at = get_last_event_at_range(params[:supplementary_service_order])
        
    if service_orders.present?
      parent_attributes, children = get_template

      respond_to do |format|
        format.xml  { render xml: service_orders.to_xml(only: {}, methods: parent_attributes, include: children, procs: get_proc(from_last_event_at, to_last_event_at, can_show_events, can_show_customer_bill?, can_show_vendor_bill?), root: 'supplementary_service_orders')}
        format.json { render json: get_json_for_list(service_orders, parent_attributes, children, from_last_event_at, to_last_event_at, can_show_events, can_show_customer_bill?, can_show_vendor_bill?) }
      end
    else
      respond_to do |format|
        format.xml  { render xml: {}.to_xml(root: 'supplementary_service_orders') }
        format.json { render json: {supplementary_service_orders: []}.as_json }
      end
    end

  end

  def update

  end

  private

  EVENT_ATTRIBUTES = [:event_type, :description, :event_location_display_name, :occurred_at, :recorded_at]
  CHARGE_LINE_ITEM_METHODS = [:description, :is_penalty, :is_tax_line, :units, :unit_charge, :unit_measure, :fixed_charge, :total_charge]
  SO_ORDER_LINE_METHODS = [:units, :units_completed]
  
   def modify_so_params(params, sp, customer, company)
    company = current_company if company.blank?
    params["service_provider_id"] =  sp.id if sp.present?
    params["customer_id"] = customer.id if customer.present?
    params['provided_service_option_id'] = get_provided_service_option_id(params, company) if params['provided_service_option_id'].present? || params['service_option'].present?
    params['provided_for_type'],params['provided_for_id'] = get_provided_for_id(params, company) if (params['provided_for_type'].present? || params['provided-for-type'].present?) && (params['provided_for_id'].present? || params['provided-for-id'].present? || params['provided_for_number'].present? || params['provided-for-number'].present?)
    params['facility_id'] = get_facility_id(params, company) if params['facility_code'].present? || params['facility-code'].present? || params['facility_id'].present? || params['facility-id'].present?
    params['executed_facility_id'] = get_facility_id(params, company, 'executed_') if params['executed_facility_code'].present? || params['executed-facility-code'].present? || params['executed_facility_id'].present? || params['executed-facility-id'].present?
    params['customer_facility_id'] = get_facility_id(params, customer.presence || company, 'customer_') if params['customer_facility_code'].present? || params['customer-facility-code'].present? || params['customer_facility_id'].present? || params['customer-facility-id'].present?
    return params.except("customer_code", "service_provider_code", "facility_code", "executed_facility_code", "service_option", "company_code", "requested_completion_date", "actual_completion_date", "start_date","customer_facility_code")
  end

  def can_show_events_for_list(attrs=nil)
    return false if attrs.present? && attrs[:supplementary_service_order].present? && attrs[:supplementary_service_order]['skip-events'].present? && (attrs[:supplementary_service_order]['skip-events'] == "Y" || attrs[:supplementary_service_order]['skip-events'] == 'y') 
    true
  end

  def can_show_vendor_bill?
    return false if @customer.present? 
    true
  end
   def can_show_customer_bill?
    return false if @service_provider.present?
    true
  end

  def get_requested_completion_date_range(so_params)
    return if so_params.blank? 
    from_time = so_params['from_requested_completion_date'].presence || so_params['from-requested-completion-date'].presence  || ""
    to_time = so_params['to_requested_completion_date'].presence || so_params['to-requested-completion-date'].presence  || ""
    from_time = "1970-01-01" if from_time.blank? && to_time.present?
    to_time = "2100-01-01" if to_time.blank? && from_time.present?
    [convert_value(from_time, :datetime), convert_value(to_time, :datetime)]
  end

  def get_actual_completion_date_range(so_params)
    return if so_params.blank? 
    from_time = so_params['from_actual_completion_date'].presence || so_params['from-actual-completion-date'].presence || ""
    to_time = so_params['to_actual_completion_date'].presence || so_params['to-actual-completion-date'].presence || ""
    from_time = "1970-01-01" if from_time.blank? && to_time.present?
    to_time = "2100-01-01" if to_time.blank? && from_time.present?
    [convert_value(from_time, :datetime), convert_value(to_time, :datetime)]
  end

  def get_start_date_range(so_params)
    return if so_params.blank? 
    from_time = so_params['from_start_date'].presence || so_params['from-start-date'].presence || ""
    to_time = so_params['to_start_date'].presence || so_params['to-start-date'].presence  || ""
    from_time = "1970-01-01" if from_time.blank? && to_time.present?
    to_time = "2100-01-01" if to_time.blank? && from_time.present?
    [convert_value(from_time, :datetime), convert_value(to_time, :datetime)]
  end

  def get_last_event_at_range(so_params)
    return if so_params.blank? || so_params[:only_events_in_range].blank? || so_params[:only_events_in_range].to_s.upcase != "Y"
    from_time = so_params['from_last_event_at'].presence ||  so_params['from-last-event-at'].presence ||""
    to_time = so_params['to_last_event_at'].presence || so_params['to-last-event-at'] || ""
    from_time = "1970-01-01" if from_time.blank? && to_time.present?
    to_time = "2100-01-01" if to_time.blank? && from_time.present?
    [convert_value(from_time, :datetime), convert_value(to_time, :datetime)]
  end


  def get_sos_list(params, company, sp, customer, can_show_events)
    return [] if params.blank?
    company = current_user.company.shipx_customer if company.blank?
    raise APIError.new(message: "Unable to find shipx customer company", status:APIError::RecordInvalid) unless company.present?
    identifier = params[CREATE_ROOT_NODE_NAME].present? && params[CREATE_ROOT_NODE_NAME][:number].presence || nil
    if identifier.present?
      _identifier = [identifier].flatten.compact.select{|id| id.to_s.starts_with?('SSO') || id.to_s.starts_with?('sso') }.map{|id| id.to_s[3..-1] } 
      number = [identifier].flatten.compact.reject{|id| id.to_s.starts_with?('SSO') || id.to_s.starts_with?('sso') } #if numbers are specified as in the number column
      sos = SupplementaryServiceOrder.where("id in (?) OR number in (?) ", _identifier, number).where('status != ?', SupplementaryServiceOrder::STATUS_CANCELED).compact
      sos = sos.select{ |so| so.present?  && so.company_id == company.id}.compact
      sos = sos.select{|so| so.customer_id == customer.id} if customer.present?
      sos = sos.select{ |so| so.service_provider_id == sp.id} if sp.present?  
      sos.compact
    else
      query = SupplementaryServiceOrder.where("company_id = ?", company.id)
      query = query.where("customer_id = ?", current_company.id) if current_company.present? && @customer.present?
      query = query.where("service_provider_id = ?", current_company.id) if current_company.present? && @service_provider.present?
      #date queries
      from_requested_completion_date, to_requested_completion_date = get_requested_completion_date_range(params[CREATE_ROOT_NODE_NAME]) if params[CREATE_ROOT_NODE_NAME].present? && (params[CREATE_ROOT_NODE_NAME]['from_requested_completion_date'].present? || params[CREATE_ROOT_NODE_NAME]['to_requested_completion_date'].present?)
      query = query.where("requested_completion_date BETWEEN ? AND ?", from_requested_completion_date, to_requested_completion_date) if from_requested_completion_date.present? && to_requested_completion_date.present?
      
      from_actual_completion_date, to_actual_completion_date = get_actual_completion_date_range(params[CREATE_ROOT_NODE_NAME]) if params[CREATE_ROOT_NODE_NAME].present? && (params[CREATE_ROOT_NODE_NAME]['from_actual_completion_date'].present? || params[CREATE_ROOT_NODE_NAME]['to_actual_completion_date'].present?)
      query = query.where("actual_completion_date BETWEEN ? AND ?", from_requested_completion_date, to_requested_completion_date) if from_actual_completion_date.present? && to_actual_completion_date.present?

      from_start_date, to_start_date = get_start_date_range(params[CREATE_ROOT_NODE_NAME]) if params[CREATE_ROOT_NODE_NAME].present? && (params[CREATE_ROOT_NODE_NAME]['from_start_date'].present? || params[CREATE_ROOT_NODE_NAME]['to_start_date'].present?)
      query = query.where("start_date BETWEEN ? AND ?", from_start_date, to_start_date) if from_start_date.present? && to_start_date.present?
      #additional queries
      query = add_criteria_filter(SupplementaryServiceOrder, modify_so_params(params[CREATE_ROOT_NODE_NAME], sp, customer, company) , query) if params[CREATE_ROOT_NODE_NAME].present?
      query = query.order('id ASC')
      
      so_includes = [:supplementary_service_order_lines]
      so_includes += [:events] if can_show_events
 
      if params[:page].present? && params[:page].to_i > 0
        query = query.includes(so_includes)
        sos = query.paginate(page: params[:page].to_i, per_page: INTEGRATION_MAX_RECORDS).all
      else
        so_ids = query.select(:id).map(&:id).first(100)
        sos = SupplementaryServiceOrder.where(id: so_ids).order('id ASC').includes(so_includes).all
      end
      sos
    end
  end
  
  def build_supplementary_service_order_lines(params, current_company)
    return [] if !params.present? || !params['service_order_lines'].present? || !params['provided_service_option_id'].present? 
    service_order_lines = [params['service_order_lines']['service_order_line']].compact.flatten
    provided_service_id = ProvidedServiceOption.find_by_id(params['provided_service_option_id'])&.provided_service&.id
    raise APIError.new(message: "Provided service option is required for building supplementaryservice order lines", status: APIError::RecordInvalid) unless provided_service_id.present?
    supplementary_service_order_lines = []
    service_order_lines.each do  |service_order_line|
      service_item_id = service_order_line['service_item_id']
      service_item = ServiceItem.where(provided_service_id: provided_service_id).find_by_id(service_item_id) if service_item_id.present?
      unless service_item.present?
        service_item_name = TranstechHelper.sanitize_str(service_order_line['service_item'])
        service_item_code = TranstechHelper.sanitize_str(service_order_line['service_item_code'])
        raise APIError.new(message: "service_item_id or service_item or service_item_code is required for every service order line" , status: APIError::RecordInvalid) unless service_item_name.present? || service_item_code.present?
        if service_item_name.present? && service_item_code.present?
          service_items = ServiceItem.where(provided_service_id: provided_service_id).select{|si| si.name.match(Regexp.new(service_item_code.to_s.gsub(/\s+/, "\\s+"),true)) && si.display_name.match(Regexp.new(service_item_name.to_s.gsub(/\s+/, "\\s+"),true))}
          service_items = service_items.select{|si| si.name&.downcase == service_item_code&.downcase && si.display_name&.downcase == service_item_name&.downcase} if service_items.size >= 1
        elsif service_item_name.present?
          service_items = ServiceItem.where(provided_service_id: provided_service_id).select{|si| si.display_name.match(Regexp.new(service_item_name.to_s.gsub(/\s+/, "\\s+"),true))}
          service_items = service_items.select{|si| si.display_name&.downcase == service_item_name&.downcase} if service_items.size >= 1
        elsif service_item_code.present?
          service_items = ServiceItem.where(provided_service_id: provided_service_id).select{|si| si.name.match(Regexp.new(service_item_code.to_s.gsub(/\s+/, "\\s+"),true))}
          service_items = service_items.select{|si| si.name&.downcase == service_item_code&.downcase} if service_items.size >= 1
        end   
        service_item = service_items.first if service_items.present?
      end
      raise APIError.new(message: "Unable to determine service item with input provided: service_item_id: #{service_item_id}, service_item: #{service_item.presence || service_item_name}" , status: APIError::RecordInvalid) unless service_item.present?
      raise APIError.new(message: "Units Completed should not be greater than units", status: APIError::RecordInvalid) if service_order_line['units_completed'].to_i > service_order_line['units'].to_i
      duplicate_lines = supplementary_service_order_lines.select{|sol| sol[:service_item_id] == service_item.id}
      supplementary_service_order_lines.delete_if{|sol| sol[:service_item_id] == service_item.id}
      if duplicate_lines.present?
        _all_units = duplicate_lines.sum{|dl| dl[:units].to_f}
        _all_units += service_order_line['units'].present? ? service_order_line['units'].to_f : 0.0
        _all_units_completed = duplicate_lines.sum{|dl| dl[:units_completed].to_f}
        _all_units_completed += service_order_line['units_completed'].present? ? service_order_line['units_completed'].to_f : 0.0
        service_order_line_hash = {service_item_id: service_item.id, units: _all_units, units_completed: _all_units_completed, unit_type: service_item.unit_type }
      else
        service_order_line_hash = {service_item_id: service_item.id, units: service_order_line['units'].presence || 0, units_completed: service_order_line['units_completed'].presence || 0, unit_type: service_item.unit_type}
      end
      supplementary_service_order_lines.push(service_order_line_hash)
    end
    return supplementary_service_order_lines
  end

  def get_provided_for_id(params, current_company)
    return nil if !current_company.present? || !params.present?
    return nil if  !(params['provided_for_type'].present? || params['provided-for-type'].present?) || !(params['provided_for_id'].present? || params['provided-for-id'].present? || params['provided_for_number'].present? || params['provided-for-number'].present?)
    _provided_for_type = params['provided_for_type'].presence || params['provided-for-type']
    provided_for_type=TranstechHelper.sanitize_str(_provided_for_type)
    _provided_for_number = params['provided_for_number'].presence || params['provided-for-number']
    provided_for_number = TranstechHelper.sanitize_str(_provided_for_number)
    provided_for_id = params['provided_for_id'].presence || params['provided-for-id']
    case provided_for_type.downcase
    when 'lr','challan'
      _provided_for_type = 'TransportOrder'
      if provided_for_id.present?
        provided_for = current_company.lrs.find_by_id(provided_for_id) || current_company.challans_or_outgoing_lrs.find_by_id(provided_for_id)
      elsif provided_for_number.present?
        provided_for = current_company.lrs.find_by_number(provided_for_number) || current_company.challans_or_outgoing_lrs.find_by_number(provided_for_number)
      end
      raise APIError.new(message: "Unable to find provided_for #{provided_for_type}:#{provided_for_id}:#{provided_for_number}", status:APIError::RecordInvalid) unless provided_for.present?
    when 'supplementaryserviceorder'
       #TODO: Should be able to get by id, vendor_reference or customer_reference
    when 'request'
      _provided_for_type = 'Request'
      if provided_for_id.present?
        provided_for = Request.find_by_id(provided_for_id) 
      elsif provided_for_number.present?
        _number = provided_for_number.gsub(/[^\d]/, '') #getting request id, because a request's reference number is a combi of R/PR/RFP and request id
        provided_for = Request.find_by_id(_number) if _number.present?
      end
      raise APIError.new(message: "Unable to find provided_for #{provided_for_type}:#{provided_for_id}:#{provided_for_number}", status:APIError::RecordInvalid) unless provided_for.present? && current_user.can_access_request?(provided_for)
    when 'vehicle'
      _provided_for_type = 'Vehicle'
      if provided_for_id.present?
        provided_for = current_company.vehicles.find_by_id(provided_for_id) 
      elsif provided_for_number.present?
        provided_for = current_company.vehicles.find_by_registration_number(provided_for_number) 
      end
      raise APIError.new(message: "Unable to find provided_for #{provided_for_type}:#{provided_for_id}:#{provided_for_number}", status:APIError::RecordInvalid) unless provided_for.present?
      raise APIError.new(message: "Cannot create service order for #{_provided_for_type}:#{provided_for&.registration_number} - not owned/managed by #{current_company&.name&.titleize}", status: APIError::RecordInvalid) unless [provided_for&.managed_by_company_id, provided_for&.owned_by_company_id].compact.include?(current_company&.id)
    when 'manifest'
      _provided_for_type = 'Manifest'
      if provided_for_id.present?
        provided_for = current_company.manifests.find_by_id(provided_for_id)
      elsif provided_for_number.present?
        provided_for = current_company.manifests.find_by_number(provided_for_number)
      end
      raise APIError.new(message: "Unable to find provided_for #{provided_for_type}:#{provided_for_id}:#{provided_for_number}", status:APIError::RecordInvalid) unless provided_for.present?
      raise APIError.new(message: "Cannot create service order for trip #{provided_for&.number} since its closed", status: APIError::RecordInvalid) if provided_for.present? && provided_for&.closed?
    else
      #TODO: LOg not supported
      raise APIError.new(message: "Unable to find provided_for #{provided_for_type}:#{provided_for_id}:#{provided_for_number}", status:APIError::RecordInvalid) 
    end
    return _provided_for_type, provided_for.id
  end

  def get_facility_id(params, current_company, param_prefix=nil)
    return nil unless current_company.present? && params.present?
    facility_name = TranstechHelper.sanitize_str(params["#{param_prefix.to_s}facility_name"])
    facility_id = TranstechHelper.sanitize_str(params["#{param_prefix.to_s}facility_id"])
    facility_code = TranstechHelper.sanitize_str(params["#{param_prefix.to_s}facility_code"])
    _facility_id = param_prefix&.to_s == "customer_" ? Facility.get_facility_id_for(current_company, facility_id || facility_code, facility_name) : Facility.get_facility_id_for(current_company, facility_id || facility_code, facility_name) || Facility.get_facility_id_for(current_company.shipx_customer, facility_id || facility_code, facility_name)
    if !_facility_id.present? && (facility_id.present? || facility_name.present? || facility_code.present?)
      raise APIError.new(message: "Unable to find #{param_prefix}facility with provided information", status: APIError::RecordInvalid)
    end
    return _facility_id
  end

  def get_provided_service_option_id(params, current_company)
    #TODO need fix `Whose provider service option id should be used
    return nil unless current_company.present? && params.present?
    if params['provided_service_option_id'].present?
      provided_service_option_id = params['provided_service_option_id']
      #this commented line was not working since a company's provided service option was different from the shipx_customer's pso for the same service, using shipx_customer's pso instead
      #_provided_supplementary_service_option_ids = @service_provider.present? ? @service_provider&.provided_supplementary_service_option_ids : current_company&.shipx_customer&.provided_supplementary_service_option_ids
      _provided_supplementary_service_option_ids = current_company&.shipx_customer&.provided_supplementary_service_option_ids
      if _provided_supplementary_service_option_ids.include?(provided_service_option_id&.to_i) && ProvidedServiceOption.where('id = ? and is_disabled = false', provided_service_option_id.to_i).present?
        return provided_service_option_id&.to_i
      else 
        return nil
      end
    end 
    if params['service_option'].present?
      service_option = TranstechHelper.sanitize_str(params['service_option'])
      #this commented line was not working since a company's provided service option was different from the shipx_customer's pso for the same service, using shipx_customer's pso instead
      #psso = @service_provider.present? ? @service_provider.provided_supplementary_service_options : current_company&.shipx_customer&.provided_supplementary_service_options
      psso = current_company&.shipx_customer&.provided_supplementary_service_options
      psso = psso.select {|pso| pso.name.match(Regexp.new(service_option.to_s.gsub(/\s+/, "\\s+"), true))}
      psso = psso.reject(&:is_disabled)
      psso = psso.select{|pso| pso.name.downcase == service_option.downcase} if psso.size > 1
      return psso.first&.id if psso.present?
    end
    raise APIError.new(message: "Unable to find service with given inputs", status: APIError::RecordInvalid)
  end

  def get_customer_id(params, current_company)
    return nil unless current_company.present? && params.present?
    customers = current_company.primary_customers
    customers_for_shipx_customer = current_company.shipx_customer.primary_customers unless current_company.shipx_customer?
    if params['customer_id'].present? || params['customer-id'].present?
      customer_id = params['customer_id'].presence || params['customer-id'].presence
      return customer_id.to_i if customer_id.to_i ==  current_company.id 
      customer = customers&.find_by_id(customer_id) || customers_for_shipx_customer&.find_by_id(customer_id)
    elsif params['customer_company_code'].present? || params['customer-company-code'].present?
      customer_company_code = TranstechHelper.sanitize_str(params['customer_company_code']).presence || TranstechHelper.sanitize_str(params['customer-company-code'])
      return current_company.id if customer_company_code == current_company.code 
      customer = customers&.find_by_code(customer_company_code) || customers_for_shipx_customer&.find_by_code(customer_company_code)
    elsif params['customer_company_name'].present? || params['customer-company-name'].present?
      customer_company_name = TranstechHelper.sanitize_str(params['customer_company_name']).presence || TranstechHelper.sanitize_str(params['customer-company-name'])
      return current_company.id if customer_company_name == current_company.name
      customer = customers&.find_by_name(customer_company_name) || customers_for_shipx_customer&.find_by_name(customer_company_name)
    elsif current_company.is_a?(Shipper)
      return current_company.id
    elsif current_company.is_a?(ServiceProvider)
      #For both vendor and shipx_customer, return shipx customer (self)
      return current_company.shipx_customer&.id
    else
      #Should never come here
      return nil
    end
    raise APIError.new(message: "Unable to find customer with provided information", status: APIError::RecordInvalid) unless customer.present?
    return customer&.id
  end
      
  def get_service_provider_id(params, current_company)
    return nil unless current_company.present? && params.present?
    service_providers = current_company.vendors
    service_providers_for_shipx_customer = current_company.shipx_customer.vendors unless current_company.shipx_customer?
    if params['service_provider_id'].present? || params['service-provider-id'].present?
      service_provider_id = params['service_provider_id'].presence || params['service-provider-id'].presence
      return service_provider_id.to_i if service_provider_id.to_i == current_company.id && current_company.is_a?(ServiceProvider)
      service_provider = service_providers&.find_by_id(service_provider_id) || service_providers_for_shipx_customer&.find_by_id(service_provider_id) 
    elsif params['service_provider_company_code'].present? || params['service-provider-company-code'].present?
      service_provider_company_code = TranstechHelper.sanitize_str(params['service_provider_company_code']).presence || TranstechHelper.sanitize_str(params['service-provider-company-code']).presence
      return current_company.id if service_provider_company_code.downcase = current_company.code.downcase && current_company.is_a?(ServiceProvider) 
      service_provider = service_providers&.find_by_code(service_provider_company_code) || service_providers_for_shipx_customer&.find_by_code(service_provider_company_code)
    elsif params['service_provider_company_name'].present?  || params['service-provider-company-name'].present?
      service_provider_company_name = TranstechHelper.sanitize_str(params['service_provider_company_name']) || TranstechHelper.sanitize_str(params['service-provider-company-name'])
      return current_company.id if service_provider_company_name.downcase = current_company.name.downcase && current_company.is_a?(ServiceProvider)
      service_provider = service_providers&.find_by_name(service_provider_company_name) || service_providers_for_shipx_customer&.find_by_name(service_provider_company_name)
    elsif current_company.is_a?(ServiceProvider)
      return current_company.id
    elsif current_company.shipx_customer.is_a?(ServiceProvider)
      return current_company.shipx_customer.id 
    else 
      # We will reach here only when shipx_customer is not service provider. 
      return nil
    end
    raise APIError.new(message: "Unable to find service provider with provided information", status: APIError::RecordInvalid) unless service_provider.present?
    return service_provider&.id
  end

  def validate_company
    @company = current_company.shipx_customer
    @customer = current_company if !current_company.shipx_customer? && @company.primary_customer?(current_company)
    @service_provider = current_company if !current_company.shipx_customer? && !@customer.present? && @company.vendor?(current_company)
  end
 

  def get_template(options={})
    parent_attributes =  [:number, :id, :status, :facility_id, :facility_code, :executed_facility_id, :executed_facility_code, :customer_facility_id, :customer_facility_code]
    parent_attributes += [:provided_service_option_id, :provided_service_option_name, :customer_id, :customer_name, :service_provider_id, :service_provider_name] 
    parent_attributes += [:provided_for_summary, :provided_for_type, :provided_for_id]
    parent_attributes += [:requested_completion_date, :start_date, :actual_completion_date]
    parent_attributes += [:notes, :vendor_reference, :customer_reference]
    
    children = Hash.new.tap do |h|
                h[:supplementary_service_order_lines] = { only: {}, methods: SO_ORDER_LINE_METHODS, 
                          include: { service_item: {only: [:id, :display_name, :unit_type], methods: [:allow_float_for_unit_type] } } } #if options[:supplementary_service_order_lines].present?
                if options.present? 
                  h[:attachments] = { only: {}, methods: [:document_file_name, :document_type] } if options[:attachments].present?
                  h[:events] = { only: {}, methods: EVENT_ATTRIBUTES } if options[:events].present?
                end
              end

    return [parent_attributes, children]
  end
  def get_proc(from_time, to_time, can_show_events=true, can_show_customer_bill=false, can_show_vendor_bill=false)
    
    _charges_proc = Proc.new do |op, rec|
      charge_line_items = rec.get_charge_line_items
      charge_line_items.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: CHARGE_LINE_ITEM_METHODS, root: 'charge-line-items', children: 'charge-line-item' ) if charge_line_items.present?
    end

    Proc.new do |op, rec| 
      (1..5).each do |a|
        label = "service_label_for_ref_#{a}".to_sym 
        label_value = rec.try(label).presence || "ref_#{a}"
        op[:builder].tag!(label_value, rec.try("ref_#{a}".to_sym)) 
      end
      op[:builder].tag!('effective_start_date', rec.applicable_start_date) if rec.provided_service_option.present? && rec.provided_service_option.applicable_date_mandatory
      op[:builder].tag!('effective_end_date', rec.applicable_end_date) if rec.provided_service_option.present? && rec.provided_service_option.applicable_date_mandatory

      if can_show_customer_bill && rec.customer_supplementary_service_order_bill.present?
        customer_supplementary_service_order_bill = rec&.customer_supplementary_service_order_bill
        customer_supplementary_service_order_bill.to_xml(builder: op[:builder], skip_instruct: true, only:{}, methods: [:number, :contract_name, :invoice_shipx_number, :invoice_status], procs: [_charges_proc], root: 'customer-supplementary-service-order-bill') if customer_supplementary_service_order_bill.present?
      else
        [].to_xml(builder: op[:builder], root: 'customer-supplementary-service-order-bill',skip_instruct: true, only: {}, methods: [],  procs:[])
      end
      if can_show_vendor_bill && rec.vendor_supplementary_service_order_bill.present?
        vendor_supplementary_service_order_bill = rec&.vendor_supplementary_service_order_bill
        vendor_supplementary_service_order_bill.to_xml(builder: op[:builder], skip_instruct: true, only:{}, methods: [:number, :contract_name, :invoice_shipx_number, :invoice_status], procs: [_charges_proc], root: 'vendor-supplementary-service-order-bill') if vendor_supplementary_service_order_bill.present?
      else
        [].to_xml(builder: op[:builder], root: 'vendor-supplementary-service-order-bill',skip_instruct: true, only: {}, methods: [],  procs:[])
      end
      events = rec.events if can_show_events 
      events = events.select{|e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time)} if from_time.present? || to_time.present?
      (can_show_events ? events : []).to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: EVENT_ATTRIBUTES, root: 'events')
    end
  end

  def get_json_for_list(sos, parent_attributes, children, from_time=nil, to_time=nil, can_show_events=false, can_show_customer_bill=false, can_show_vendor_bill=false)
    
    Hash.new.tap do |hash|
      hash[:supplementary_service_orders] = sos.map do |so|
        so_hash = so.as_json(only: {}, methods: parent_attributes, include: children, root: :supplementary_service_order)
        so_hash[:customer_supplementary_service_order_bill] = so&.customer_supplementary_service_order_bill.as_json(only:{}, methods: [:number, :contract_name,  :invoice_status, :invoice_shipx_number, :total_charge], include: {charge_line_items: {only:{}, methods: CHARGE_LINE_ITEM_METHODS} }) if can_show_customer_bill &&  so&.customer_supplementary_service_order_bill.present?
        so_hash[:vendor_supplementary_service_order_bill] = so&.vendor_supplementary_service_order_bill.as_json(only:{}, methods: [:number, :contract_name,  :invoice_status, :invoice_shipx_number, :total_charge], include: {charge_line_items: {only:{}, methods: CHARGE_LINE_ITEM_METHODS } }) if can_show_vendor_bill && so&.vendor_supplementary_service_order_bill.present?
        events = so.events if can_show_events 
        events = events.select{|e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time)} if from_time.present? || to_time.present?
        so_hash[:events] = events.as_json(only: {}, methods:EVENT_ATTRIBUTES, root: 'event') if can_show_events
        so_hash
      end
    end
  end

end
