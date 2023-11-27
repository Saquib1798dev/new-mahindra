class Integration::RatesController < Integration::IntegrationsController 
  before_filter :authenticate_api_user
  #ssl_required :find

  def find
    rf = get_rate_finder(params[:rates])
    validate_rate_finder(rf)
    rates = rf.rates
    render_response(rates.to_xml(root: :rates))
  end

   def revise_rate
    contract_id = params[:contract_id]
    service_provider_company = Company.where(id: params[:rating_rule][:service_provider_id]).first
    raise ActiveRecord::RecordNotFound, "Service Provider not found. Id should not be blank/invalid." if service_provider_company.blank?
    contract = get_contract_based_on_attrs(params, service_provider_company)
    raise ActiveRecord::RecordNotFound, "contract not found. Company_id/ IO_number/ provided_service_option_id should not be blank/invalid." if contract.blank?
    lane = Lane.where("name like ?", "#{params[:rating_rule][:lane_name]}").where(service_provider_id: service_provider_company.id).first
    raise ActiveRecord::RecordNotFound, "Lane not found. Id should not be blank/invalid." if lane.blank?
    lane_service = LaneService.where(lane_id: lane.id, provided_service_option_id: contract.provided_service_option_id).first

    product_category_id = CategoryCode.where(name: params[:rating_rule][:product_category], company_id: service_provider_company.id).pluck(:id).first if params[:rating_rule][:product_category].present?
    serviced_truck_category_id = ServicedTruckCategory.joins(:truck_category).where("truck_categories.name = ? AND serviced_truck_categories.service_provider_id = ?", params[:rating_rule][:vehicle_type], service_provider_company.id).pluck(:id).first
    @rr = RatingRule.where(lane_service_id: lane_service.id, contract_id: contract.id, revised: false, serviced_truck_category_id: serviced_truck_category_id, product_category_id: product_category_id, charge_type: params[:rating_rule][:charge_type], unit: params[:rating_rule][:unit_type] ).first

    raise ActiveRecord::RecordNotFound, "RatingRule not found. Id should not be blank/invalid." if @rr.blank?
    if (params[:rating_rule][:start_date].to_date < contract.start_date || params[:rating_rule][:start_date].to_date > contract.end_date)
        raise APIError.new(message: "Effective dates should be between the contract effective dates", status: APIError::RecordInvalid, code: "API00040")
    elsif @rr.present? && @rr.revised == false && (@rr.min_charges.to_f != params[:rating_rule][:min_charges].to_f || @rr.forward_transportation_charges_per_unit.to_f != params[:rating_rule][:forward_transportation_charges_per_unit].to_f || @rr.start_date != params[:rating_rule][:start_date].to_date || @rr.fixed_charges_per_unit.to_f != params[:rating_rule][:fixed_charges_per_unit])
      flag = revise_and_create_rr(params)
      if flag
        new_rr = RatingRule.where(lane_service_id: lane_service.id, contract_id: contract.id, revised: false, serviced_truck_category_id: serviced_truck_category_id, product_category_id: product_category_id, charge_type: params[:rating_rule][:charge_type] ).first
        respond_to do |format|
          format.xml  { render :xml => lane.to_xml(only: [:name]) }
          format.json { render :json => lane.as_json(only: [:name]) }
        end
      else
        raise APIError.new(message: "Rate revision for the rating rule failed.", status: APIError::RecordInvalid, code: "API00040")
      end
    else
      raise APIError.new(message: "Rate revision for the rating rule failed.", status: APIError::RecordInvalid, code: "API00040")
    end
  end

  def get_contract_based_on_attrs(params, service_provider_company)
    internal_order = InternalOrder.where(number: params[:rating_rule][:io_number]).first
    company = Company.where(id: params[:rating_rule][:company_id]).first
    vendor = service_provider_company.vendor?(company.id) ? company : service_provider_company
    customer = service_provider_company.customer?(company.id) ? company : service_provider_company
    provided_service_option = get_provided_service_option(params[:rating_rule][:provided_service_option], service_provider_company)
    contract = Contract.where(internal_order_id: internal_order.nil? ? nil : internal_order.id,
            customer_id: customer.id, vendor_id: vendor.id,
            provided_service_option_id: provided_service_option.nil? ? nil : provided_service_option.id).first
  end

  def get_provided_service_option(code, cc)
    _pso = cc.provided_service_options.select { |ps| ps.name.match(Regexp.new(TranstechHelper.sanitize_str(code).to_s.strip.gsub(/\s+/, "\\s+"), true)) }
    _pso = _pso.reject(&:is_disabled)
    _pso = _pso.reject{ |pso| pso.provided_service.service_for == ProvidedService::BUY_SIDE}
    _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
    _pso.size == 1 ? _pso.first : nil
  end
  
  private

  def get_rate_finder(params)
    params = {} if params.blank?
    current_company = @current_user.try(:employed_by)
    params[:type] ||= 'Vendor'
    customer_id, customer_code = get_customer_info(params, current_company)
    vendor_id, vendor_code = get_vendor_info(params, current_company)
    RateFinder.new(customer_code: customer_code, customer_id: customer_id,
                   vendor_code: vendor_code, vendor_id: vendor_id,
                   origin_city: params[:origin_city], origin_state: params[:origin_state],
                   destination_city: params[:destination_city], destination_state: params[:destination_state],
                   service_name: params[:service_name], vehicle_type: params[:vehicle_type], request_date: params[:request_date])
  end

  def get_customer_info(params, current_company)
    params[:type].present? && params[:type] == 'Customer' ?  
            [params[:customer_id], params[:customer_code]] : 
            [current_company.id, current_company.code]
  end

  def get_vendor_info(params, current_company)
    params[:type].present? && params[:type] == 'Vendor' ?  
            [params[:vendor_id], params[:vendor_code]] : 
            [current_company.id, current_company.code]
  end

  def validate_rate_finder(rf)
    unless rf.valid?
      message = rf.errors.join(", ")
      raise APIError.new(message: message, status: APIError::RecordInvalid, code: "API000007") unless rf.valid?
    end
  end

  def revise_and_create_rr(params)
    RatingRule.shipx_transaction { @rr.revise_and_create_rating_rule(params[:rating_rule]) }
  end

end
