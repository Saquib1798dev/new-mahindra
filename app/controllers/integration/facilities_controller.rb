class Integration::FacilitiesController < Integration::IntegrationsController
  #ssl_required :create, :update
  before_filter :authenticate_api_user

  before_filter :validate_company_and_get_customer, :except => [:manage,:listing_facilities]
  before_filter :get_facility, :except => [:create, :manage, :listing_facilities]
  before_filter :only => [:create, :update, :manage ] {|c| c.api_authorize_filter(:execute_facility_manage_apis) }

  FACILITY_UPDATE_ATTRIBUTES = [:name, :address_line1, :address_line2, :address_line3, :city, :district, :pin, :state, :is_ship_from_address, :is_ship_to_address, :phone_number, :fax_number, :gst_no, :tin, :facility_ref1, :facility_ref2, :facility_ref3,:is_invoice_facility]
  HOLD_TYPE_INCLUDE_LIST= [:hold_type]
  
  def listing_facilities
    unless current_user
      render json: { status: "error", message: "User not logged in" }, status: :not_found and return
    end
    begin
      facilities_params = params.with_indifferent_access
        if facilities_params[:shipper_id].present?
          @shipper = Shipper.find_by(id: facilities_params[:shipper_id])
          unless @shipper
            render json: { status: "error", message: "Shipper not found" }, status: :not_found and return
          end
          @facilities = @shipper.facilities.to_a.sort_by(&:created_at)
        else
          @company = current_user.try(:employed_by)
          @facilities = @company.facilities.to_a.sort_by(&:created_at)
        end
        render json: { status: "success", data: @facilities }, status: :ok
    rescue StandardError => e
      render json: { status: "error", message: e.message }, status: :internal_server_error
    end
  end

  def create
    params[:facility][:created_for] = current_company.shipx_customer_company_relation(@customer)
    status, error, facility, user = @current_company.add_facility_user_and_relationship(sanitize_multi_child_nodes(params[:facility]), @customer, CUSTOMER, from_api=true)

    raise APIError, error unless status
    render_response(facility.to_xml(:only => FACILITY_INCLUDE_LIST, methods: [:facility_category_name], :include => {:users => {:only => USER_INCLUDE_LIST}}))
  end

  def update
    new_attrs = {}

    FACILITY_UPDATE_ATTRIBUTES.each do |attribute|
      if params[:facility].keys.include?(attribute.to_s)
        if attribute.to_s == "city"
          new_attrs[attribute] = City.get_city_by_alias(params[:facility][attribute],params[:facility][:state])
        elsif attribute.to_s == "phone_number"
          new_attrs[attribute] = TranstechHelper.normalize_phone(params[:facility][attribute])
        else
          new_attrs[attribute] = params[:facility][attribute]
          new_attrs[attribute] ||= false if Facility.columns_hash[attribute.to_s].type == :boolean
        end
      end
    end
    new_attrs[:created_for] = current_company.shipx_customer_company_relation(@facility.company)
    new_attrs[:created_through] = THROUGH_API
    @facility.update_attributes!(new_attrs) if new_attrs.present?
    render_response(@facility.to_xml(:only => FACILITY_INCLUDE_LIST, methods: [:facility_category_name], :include => {:users => {:only => USER_INCLUDE_LIST}}))
  end

  def manage
    attrs = params[:facility].except(:holds)
    raise APIError.new(message: "Please provide the facility details", status: APIError::RecordInvalid) if attrs.blank? || (attrs[:id].blank? && attrs[:code].blank? && attrs[:name].blank?)
    current_company = @current_user.employed_by
    facilities = current_company.facilities_for(attrs[:id], attrs[:code], attrs[:name])
    facility = facilities.select{|f| attrs[:id].present? || f.code.to_s.downcase == attrs[:code].to_s.strip.downcase}.last

    raise APIError.new(message: "Invalid facility id", status: APIError::RecordNotFound) if attrs[:id].present? && facility.blank?

    attrs[:state] = State.get_state_name(attrs[:state]) || attrs[:state]
    attrs[:city] = City.get_city_by_alias(attrs[:city], attrs[:state]) || attrs[:city]

    attrs[:is_ship_from_address] = ['y', 'true', 'yes'].include?(attrs[:is_ship_from_address].to_s.downcase)
    attrs[:is_ship_to_address] = ['y', 'true', 'yes'].include?(attrs[:is_ship_to_address].to_s.downcase)
    attrs[:is_invoice_facility] = ['y','true','yes'].include?(attrs[:is_invoice_facility].to_s.downcase)
    if attrs[:facility_category].present?
      cc = CategoryCode.code_objects_for(FACILITY, current_company.try(:id)).detect{|cc| cc.name.upcase == attrs[:facility_category].upcase }
      raise APIError.new(message: "Invalid facility Category #{attrs[:facility_category]}", status: APIError::RecordInvalid, code: "API00044") if cc.blank?
      attrs[:facility_category] = cc
    end
    attrs[:area_office_facility_id] = attrs[:area_office_code].present? ? get_area_office_facility_id(attrs[:area_office_code], current_company) : nil
    attrs[:regional_office_facility_id] = attrs[:regional_office_code].present? ? get_regional_office_facility_id(attrs[:regional_office_code], current_company) : nil
    attrs.delete_if{|k,v| (k.to_s == "area_office_code" || k.to_s == "regional_office_code")}
    attrs[:created_for] = current_company.shipx_customer_company_relation(current_company)
    Facility.transaction do
      if facility.blank?
        status, error, facility, user = current_company.add_facility_user_and_relationship(sanitize_multi_child_nodes(attrs), current_company, nil, from_api=true)
        add_hold_types(facility, current_company, params[:facility][:holds]) if facility.present? && params[:facility][:holds].present? && status
        raise APIError.new(message: error, status: APIError::RecordInvalid, code: "API00043") unless status
      else
        facility.update_attributes!(attrs)
        add_hold_types(facility, current_company, params[:facility][:holds],false) if facility.present? && params[:facility][:holds].present?
      end
    end
    render_response(facility.to_xml(:only => FACILITY_INCLUDE_LIST, methods: [:facility_category_name, :area_office_name, :regional_office_name], :include => {holds: {only: [], include: {hold_type: {only: HOLD_TYPE_INCLUDE_LIST}}}}))
  end

  private


  def add_hold_types(facility, creator, holds, facility_create = true)
    entityable_type = facility.class.name
    entity_type = HoldType::ENTITY_TYPE['Branch/Facilities']
    hold_types = HoldType.fetch_entity(entity_type)
    holds[:hold] = [holds[:hold]]
    holds[:hold] = holds[:hold].flatten.select {|h| h[:hold_state] } if facility_create
    hold_type_passed = holds[:hold].flatten.map {|v| v[:hold_type]}
    params = adding_params(facility,hold_type_passed,entity_type,hold_types) if hold_type_passed.present?
    if facility_create
      Hold.create_hold_details(facility,params,false) if hold_type_passed.present?
    else
      params_for_create = {}
      params_for_remove = {}

      holds[:hold].flatten.each do |h|
        if h[:hold_state]
          hold_type_passed = holds[:hold].flatten.select {|h| h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_create = adding_params(facility,hold_type_passed,entity_type,hold_types)
          params_for_create[:hold_type][:ids] = params_for_create[:hold_type][:ids] - facility.holds.map(&:hold_type_id).map(&:to_s)
        else
          hold_type_passed = holds[:hold].flatten.select {|h| !h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_remove = adding_params(facility,hold_type_passed,entity_type,hold_types)
          #params_for_remove[:hold_type][:ids] = facility.holds.map(&:hold_type_id).map(&:to_s) - params_for_remove[:hold_type][:ids]
          params_for_remove[:hold] = {}
          facility.holds.each do |f|
            params_for_remove[:hold]["#{f.hold_type_id}"] = f.id
          end
        end
      end
      Hold.create_hold_details(facility,params_for_create,false) if params_for_create.present?
      Hold.remove_hold_details(facility,params_for_remove,false) if params_for_remove[:hold].present?
    end
  end

  def adding_params(facility,hold_type_passed,entity_type,hold_types)
    hold_type_ids = hold_types.where(hold_type: hold_type_passed).pluck('id')
    raise APIError.new(message: "Invalid Hold Type", status: APIError::RecordInvalid, code: "API00042") if hold_type_passed.size != hold_type_ids.size
    params = {type: entity_type, current_user_id: @current_user.id, hold_type: {ids:  hold_type_ids.map(&:to_s) }}
    hold_types.each do |ht|
      params[:hold_type][ht.id.to_s] = {remarks: "Through API", date_and_time: Time.now.to_s}
    end
    params
  end

  def validate_company_and_get_customer
    company_id = params[:facility].present? && params[:facility][:company_id].present? ? params[:facility][:company_id] : nil
    @current_company = @current_user.employed_by

    if company_id.present?
      if @current_company.relationship_company?(company_id) || @current_company.id == company_id.to_i
      else
        raise ActiveRecord::RecordNotFound, "Couldn't find vendor/customer with ID=#{company_id}"
      end
    else
      raise ActiveRecord::RecordNotFound, "Please provide company_id"
    end

    @customer   = Company.find(company_id)
  end

  def get_facility
    facility_id = params[:id].present? ? params[:id] : nil
    @facility = @customer.facilities.find_by_id(facility_id) if @customer

    raise ActiveRecord::RecordNotFound, "Couldn't find facility with ID=#{facility_id} for Vendor/Customer ID=#{@customer.try(:id)}" if @facility.blank?
  end

  def get_area_office_facility_id(code, company)
    return if code.blank?
    return if !company.shipx_customer?
    facility_id = company.facilities.find_by_code(code).try(:id)
    raise ActiveRecord::RecordNotFound, "Invalid Area Office Facility" if facility_id.blank?
    facility_id
  end

  def get_regional_office_facility_id(code, company)
    return if code.blank?
    return if !company.shipx_customer?
    facility_id = company.facilities.find_by_code(code).try(:id)
    raise ActiveRecord::RecordNotFound, "Invalid Regional Office Facility" if facility_id.blank?
    facility_id
  end

end