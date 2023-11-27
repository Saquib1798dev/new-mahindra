class ServiceOrderImport < BaseImport
  attr_accessor :current_company, :current_user

  FIELDS = {'number'                         => { title: 'Number'},
            'start_date'                     => { title: 'Start Date', type: :datetime},
            'requested_completion_date'      => { title: 'Requested Date', type: :datetime},
            'customer_reference'             => { title: 'Customer Reference'},
            'vendor_reference'               => { title: 'Vendor Reference'},
            'effective_start_date'           => { title: 'Effective Start Date', type: :datetime},
            'effective_end_date'             => { title: 'Effective End Date', type: :datetime},
            'ref_1'                          => { title: 'Ref1'},
            'ref_2'                          => { title: 'ref2'},
            'ref_3'                          => { title: 'ref3'},
            'ref_4'                          => { title: 'ref4'},
            'ref_5'                          => { title: 'ref5'},
            'service_provider_company_id'    => { title: 'Service Provider ID', :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'service_provider_company_code'  => { title: 'Service Provider Code', :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'service_provider_company_name'  => { title: 'Service Provider Name', :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'customer_company_id'            => { title: 'Customer ID', :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'customer_company_code'          => { title: "Customer Code", :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'customer_company_name'          => { title: "Customer Name", :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'service_option'                 => { title: 'Service Option', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
            'facility_id'                    => { title: 'Facility ID'},
            'facility_code'                  => { title: 'Facility Code'},
            'facility_name'                  => { title: 'Facility Name'},
            'executed_facility_code'         => { title: 'Executed Facility Code'},
            'executed_facility_id'           => { title: 'Executed Facility ID'},
            'executed_facility_name'         => { title: 'Executed Facility Name'},
            'customer_facility_id'           => { title: 'Customer Facility ID'},
            'customer_facility_code'         => { title: 'Customer Facility Code'},
            'provided_for_id'                => { title: 'Provided For ID'},
            'provided_for_type'              => { title: 'Provided For Type', :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'provided_for_number'            => { title: 'Provided For Number', :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'service_item_id'                => { title: 'Service Item ID', line: true, :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'service_item_name'              => { title: 'Service Item Name', line: true, :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'service_item_code'              => { title: 'Service Item Code', line: true, :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
            'units'                          => { title: 'Units', line: true},
            'units_completed'                => { title: 'Units Completed', line: true},
            'actual_completion_date'         => { title: 'Actual Completion Date', type: :datetime},
            'is_completed'                   => { title: 'Is Completed', type: :boolean, modifier: proc{|i,x,v| i.set_completed(x)}}
           }

  CONFIG = { model:                SupplementaryServiceOrder,
             dbaction:             :master,
             custom_update_action: :service_order_create_or_update
           }

  def service_order_create_or_update(primary_hash, data_object, live_run)
    params = data_object[:header].except(:missing_value_fields).with_indifferent_access
    params['service_order_lines'] = data_object[:lines].map{|k| k.except(:missing_value_fields).with_indifferent_access}
    current_company = creator_company
    current_user = User.find(file_upload_user_id)
    params['company_id'] = current_company.shipx_customer.id
    params['service_provider_id'] = get_service_provider_id(params, current_company)
    params['customer_id'] = get_customer_id(params, current_company)
    params['provided_service_option_id'] = get_provided_service_option_id(params, current_company)
    params['facility_id'] = get_facility_id(params, current_company)
    params['executed_facility_id'] = get_facility_id(params, current_company, 'executed_')
    raise APIError.new(message: "Unable to find Executed facility with provided information", status: APIError::RecordInvalid) unless params['executed_facility_id'].present?
    _customer_company = Company.find_by_id(params['customer_id']) if params['customer_id'].present?
    _customer_company = current_company if _customer_company.blank?
    params['customer_facility_id'] = get_facility_id(params, _customer_company, 'customer_') if params.present? && (params['customer_facility_id'].present? || params['customer_facility_code'].present?)
    params['provided_for_type'],params['provided_for_id'] = get_provided_for_id(params, current_company, current_user)
    params['requested_completion_date'] = params.present? && params['requested_completion_date'].present? ? params['requested_completion_date'].try(:to_datetime).presence || Time.now : Time.now
    #for effective/applicable dates incase they are mandatory for the provided service option
    pso = ProvidedServiceOption.find_by_id(params['provided_service_option_id']) if params.present? && params['provided_service_option_id'].present?
    if pso.present? && pso.applicable_date_mandatory && (pso.service_category_name == "Generic Supplementary" || pso.service_category_name == "Vehicle Supplementary")
      params['applicable_start_date'] = params['effective_start_date'].try(:to_datetime) if params.present? && params['effective_start_date'].present? 
      params['applicable_end_date'] =  params['effective_end_date'].try(:to_datetime) if params.present? && params['effective_end_date'].present?
    else
      params['applicable_start_date'] = nil
      params['applicable_end_date'] = nil
    end
    raise APIError.new(message: "Cannot create supplementary service order for the credit/debit note Service #{pso&.provided_service&.service&.name}.", status: APIError::RecordInvalid) if pso.present? && pso.provided_service&.is_credit_debit_note_service
    validate(params, current_company)
    supplementary_service_order_params = params
    @supplementary_service_order = SupplementaryServiceOrder.new
    @supplementary_service_order.attributes = supplementary_service_order_params.reject{|k,v| !@supplementary_service_order.attributes.keys.member?(k.to_s) }
    @supplementary_service_order.created_through = "Through Import (#{document_file_name})" 
    @supplementary_service_order.is_completed = params['is_completed']
    @supplementary_service_order.supplementary_service_order_lines_attributes = build_supplementary_service_order_lines(params, current_company)
    @supplementary_service_order.save!
  end

  def set_completed(value)
    value == true || ["y", "yes"].include?(value.to_s.try(:downcase))
  end

  def validate(attrs, current_company = nil)
    errors = []
    if attrs['effective_start_date'].present? && attrs['effective_end_date'].present?
      if attrs['effective_start_date'] > attrs['effective_start_date']
        errors << "Invalid Effective end date"
      end
    end
    if attrs['applicable_start_date'].present? && attrs['applicable_end_date'].present?
      if attrs['applicable_start_date'] > attrs['applicable_end_date']
        errors << "Invalid Applicable end date"
      end
    end

    if attrs['provided_for_type'] == 'Manifest' && attrs['provided_for_id'].present?
      provided_for = current_company.manifests.where(id: attrs['provided_for_id']).last
      raise APIError.new(message: "Cannot create service order for trip #{provided_for&.number} since its closed", status: APIError::RecordInvalid) if provided_for.present? && provided_for&.closed?
      pso = ProvidedServiceOption.find_by_id(attrs['provided_service_option_id'])
      pso_owner_company = current_company&.shipx_customer
      customers_to_be_provided_for = provided_for&.trip_order.present? ? [provided_for&.trip_order&.shipper] : (provided_for&.lane&.shipper.present? ? [provided_for&.lane&.shipper] : provided_for&.lane&.shippers)
      customers = customers_to_be_provided_for.select{|c| pso.can_customer_be_provided_supplementary_service(c)} if customers_to_be_provided_for.present?
      customers = customers.collect{|c| c.id  } if customers.present?
      passed_customer = Company.find_by_id(attrs['customer_id'])
      if provided_for.present? && customers.blank?
            if pso.present? && pso_owner_company.present?
              if current_company.shipx_customer? && pso_owner_company&.id == current_company&.id
                customers = pso.supplementary_service_providable_customers.collect{|c| c[:company]&.id   }
              elsif pso_owner_company&.vendor?(current_company)
                customers = [pso_owner_company.id]
              else
                # This should happen if current company is a shipper. Even if worst case, send back her own info
                customers = [current_company.id]
              end
            else
              # Should not come here. But if it comes, send self back.
              customers = [current_company.id]
            end
      end
      raise APIError.new(message: "Unable to find valid customer with provided information", status: APIError::RecordInvalid) if customers.blank? || !customers.include?(passed_customer&.id)
    end
  end

  def get_service_provider_id(params, current_company)
    return nil unless current_company.present? && params.present?
    service_providers = current_company.vendors
    service_providers_for_shipx_customer = current_company.shipx_customer.vendors unless current_company.shipx_customer?
    if params['service_provider_company_id'].present?
      service_provider_id = params['service_provider_company_id']
      return service_provider_id.to_i if service_provider_id.to_i == current_company.id && current_company.is_a?(ServiceProvider)
      service_provider = service_providers&.find_by_id(service_provider_id) || service_providers_for_shipx_customer&.find_by_id(service_provider_id) 
    elsif params['service_provider_company_code'].present? && params['service_provider_company_name'].present?
      service_provider_company_code = params['service_provider_company_code']
      service_provider_company_name = params['service_provider_company_name']
      return current_company.id if service_provider_company_code.downcase == current_company.code.to_s.downcase && service_provider_company_name.downcase == current_company.name.downcase && current_company.is_a?(ServiceProvider) 
      service_provider = service_providers.where(code: service_provider_company_code, name: service_provider_company_code).try(:last).presence || 
                         service_providers_for_shipx_customer&.where(code: service_provider_company_code, name: service_provider_company_code).try(:last)
    elsif params['service_provider_company_code'].present?
      service_provider_company_code = params['service_provider_company_code']
      return current_company.id if service_provider_company_code.downcase == current_company.code.to_s.downcase && current_company.is_a?(ServiceProvider) 
      service_provider = service_providers&.find_by_code(service_provider_company_code) || service_providers_for_shipx_customer&.find_by_code(service_provider_company_code)
    elsif params['service_provider_company_name'].present?
      service_provider_company_name = params['service_provider_company_name']
      return current_company.id if service_provider_company_name.downcase == current_company.name.downcase && current_company.is_a?(ServiceProvider)
      service_provider = service_providers&.find_by_name(service_provider_company_name) || service_providers_for_shipx_customer&.find_by_name(service_provider_company_name)
    # elsif current_company.is_a?(ServiceProvider)
    #   return current_company.id
    # elsif current_company.shipx_customer.is_a?(ServiceProvider)
    #   return current_company.shipx_customer.id 
    else 
      # We will reach here only when shipx_customer is not service provider. 
      return nil
    end
    raise APIError.new(message: "Unable to find service provider with provided information", status: APIError::RecordInvalid) unless service_provider.present?
    return service_provider&.id
  end

  def get_customer_id(params, current_company)
    return nil unless current_company.present? && params.present?
    customers = current_company.primary_customers
    customers_for_shipx_customer = current_company.shipx_customer.primary_customers unless current_company.shipx_customer?
    if params['customer_company_id'].present? 
      customer_id = params['customer_company_id']
      return customer_id.to_i if customer_id.to_i ==  current_company.id 
      customer = customers&.find_by_id(customer_id) || customers_for_shipx_customer&.find_by_id(customer_id)
    elsif params['customer_company_code'].present? && params['customer_company_name'].present?
      customer_company_code = params['customer_company_code']
      customer_company_name = params['customer_company_name']
      return current_company.id if customer_company_code.to_s.downcase == current_company.code.to_s.downcase && customer_company_name == current_company.name
      customer = customers.where(code: customer_company_code, name: customer_company_name).try(:last).presence || 
                 customers_for_shipx_customer&.where(code: customer_company_code, name: customer_company_name).try(:last)
    elsif params['customer_company_code'].present?
      customer_company_code = params['customer_company_code']
      return current_company.id if customer_company_code.to_s.downcase == current_company.code.to_s.downcase
      customer = customers&.find_by_code(customer_company_code) || customers_for_shipx_customer&.find_by_code(customer_company_code)
    elsif params['customer_company_name'].present?
      customer_company_name = params['customer_company_name']
      return current_company.id if customer_company_name == current_company.name
      customer = customers&.find_by_name(customer_company_name) || customers_for_shipx_customer&.find_by_name(customer_company_name)
    # elsif current_company.is_a?(Shipper)
    #   return current_company.id
    # elsif current_company.is_a?(ServiceProvider)
    #   #For both vendor and shipx_customer, return shipx customer (self)
    #   return current_company.shipx_customer&.id
    else
      #Should never come here
      return nil
    end
    raise APIError.new(message: "Unable to find customer with provided information", status: APIError::RecordInvalid) unless customer.present?
    return customer&.id
  end

  def build_supplementary_service_order_lines(params, current_company)
    return [] if !params.present?
    service_order_lines = params['service_order_lines'].compact.flatten
    provided_service_id = ProvidedServiceOption.find_by_id(params['provided_service_option_id'])&.provided_service&.id
    raise APIError.new(message: "Provided service option is required for building supplementary Service order lines", status: APIError::RecordInvalid) unless provided_service_id.present?
    supplementary_service_order_lines = []
    service_order_lines.each do  |service_order_line|
      service_item_id = service_order_line['service_item_id']
      service_item = ServiceItem.where(provided_service_id: provided_service_id).find_by_id(service_item_id) if service_item_id.present?
      unless service_item.present?
        service_item_name = service_order_line['service_item_name']
        service_item_code = service_order_line['service_item_code']
        next unless service_item_name.present? || service_item_code.present?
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

  def get_provided_for_id(params, current_company, current_user)
    return nil if !current_company.present? || !params.present?
    return nil if params['provided_for_type'].blank? || !(params['provided_for_id'].present? || params['provided_for_number'].present?)
    provided_for_type = params['provided_for_type']
    provided_for_number = params['provided_for_number']
    provided_for_id = params['provided_for_id']
    case provided_for_type.downcase
    when 'lr','challan'
      _provided_for_type = 'TransportOrder'
      if provided_for_id.present?
        provided_for = current_company.find_deliverable_consignment_by_id(provided_for_id) || current_company.challans_or_outgoing_lrs.find_by_id(provided_for_id)
      elsif provided_for_number.present?
        provided_for = current_company.find_deliverable_consignment_by_number(provided_for_number) || current_company.challans_or_outgoing_lrs.find_by_number(provided_for_number)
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
        provided_for_number = Vehicle.sanitize(provided_for_number)
        provided_for = current_company.vehicles.find_by_registration_number(provided_for_number) 
      end
      raise APIError.new(message: "Unable to find provided_for #{_provided_for_type}:#{provided_for_id}:#{provided_for_number}", status:APIError::RecordInvalid) unless provided_for.present?
      raise APIError.new(message: "Cannot create service order for #{_provided_for_type}:#{provided_for&.registration_number} - not owned/managed by #{current_company&.name&.titleize}", status: APIError::RecordInvalid) unless [provided_for&.managed_by_company_id, provided_for&.owned_by_company_id].compact.include?(current_company&.id)
    when 'manifest'
      _provided_for_type = 'Manifest'
      if provided_for_id.present?
        provided_for = current_company.manifests.find_by_id(provided_for_id)
      elsif provided_for_number.present?
        provided_for = current_company.manifests.find_by_number(provided_for_number)
      end
      raise APIError.new(message: "Unable to find provided_for #{provided_for_type}:#{provided_for_id}:#{provided_for_number}", status:APIError::RecordInvalid) unless provided_for.present?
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
      service_option = params['service_option']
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

end
