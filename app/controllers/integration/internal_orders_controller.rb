class Integration::InternalOrdersController < Integration::IntegrationsController
  before_action :authenticate_api_user
  HOLD_TYPE_INCLUDE_LIST= [:hold_type]
  VALID_ATTRS = [:id, :number, :description, :status, :customer_id, :start_date, :end_date, :service_category_id, :provided_service_id, :profit_center, :cost_center, :business_area, :invoice_facility_id, :invoice_facility_name, :invoice_facility_state, :plant, :branch_name, :location_name, :controlling_area, :delivery_address, :company_code, :project_manager_name, :order_type, :order_category, :statistical, :primary_vertical, :secondary_vertical, :network_vertical, :industry, :opportunity, :group, :group_extension, :cluster, :tax_classification_for_output_services, :holds_list,:sub_activity]

  def manage
    if create_or_update_internal_orders
      render_response(@recorded_internal_orders.to_a.to_xml(:only=>{}, include: {holds: {only: [], include: {hold_type: {only: HOLD_TYPE_INCLUDE_LIST}}}}, :methods=> [:id, :number, :customer_name], :root=>'internal_orders'))
    else
      exception_message(@recorded_internal_orders.to_a.map{|_io| _io.errors.full_messages.map{|e_msg| "#{_io.number} #{e_msg}"} }.flatten.uniq.compact.join(', ').presence || "Unable to create/update Internal orders")
    end
  end

 private

  def create_or_update_internal_orders
    update_attrs, create_attrs = validate_and_modify_params.partition{|_h| _h[:id].present?}
    InternalOrder.transaction do
      @recorded_internal_orders = create_attrs.present? ? @current_company.customer_internal_orders.create(create_attrs) : []
      update_attrs.each do |u_attrs|
        rec = @internal_orders.detect{|_io| _io.id == u_attrs[:id]}
        if rec.present?
          rec.update_attributes(u_attrs)
          @recorded_internal_orders << rec
        end
      end
      @recorded_internal_orders.each do |io|
        add_hold_types(io, current_company, io.holds_list ,false) if io.present? && io.holds_list.present?
      end
    end
  end

  def add_hold_types(internal_order, creator, holds, internal_order_create = true)
    entityable_type = internal_order.class.name
    entity_type = HoldType::ENTITY_TYPE['InternalOrder']
    hold_types = HoldType.fetch_entity(entity_type)
    holds[:hold] = [holds[:hold]]
    holds[:hold] = holds[:hold].flatten.select {|h| h[:hold_state] } if internal_order_create
    hold_type_passed = holds[:hold].flatten.map {|v| v[:hold_type]}
    params = adding_params(internal_order,hold_type_passed,entity_type,hold_types) if hold_type_passed.present?
    if internal_order_create
      Hold.create_hold_details(internal_order,params,false) if hold_type_passed.present?
    else
      params_for_create = {}
      params_for_remove = {}

      holds[:hold].flatten.each do |h|
        if h[:hold_state]
          hold_type_passed = holds[:hold].flatten.select {|h| h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_create = adding_params(internal_order,hold_type_passed,entity_type,hold_types)
          params_for_create[:hold_type][:ids] = params_for_create[:hold_type][:ids] - internal_order.holds.map(&:hold_type_id).map(&:to_s)
        else
          hold_type_passed = holds[:hold].flatten.select {|h| !h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_remove = adding_params(internal_order,hold_type_passed,entity_type,hold_types)
          #params_for_remove[:hold_type][:ids] = internal_order.holds.map(&:hold_type_id).map(&:to_s) - params_for_remove[:hold_type][:ids]
          params_for_remove[:hold] = {}
          internal_order.holds.each do |f|
            params_for_remove[:hold]["#{f.hold_type_id}"] = f.id
          end
        end
      end
      Hold.create_hold_details(internal_order,params_for_create, false) if params_for_create.present?
      Hold.remove_hold_details(internal_order,params_for_remove, false) if params_for_remove[:hold].present?
    end
  end
  
  def adding_params(internal_order,hold_type_passed,entity_type,hold_types)
    hold_type_ids = hold_types.where(hold_type: hold_type_passed).pluck('id')
    raise APIError.new(message: "Invalid Hold Type", status: APIError::RecordInvalid, code: "API00042") if hold_type_passed.size != hold_type_ids.size
    params = {type: entity_type, current_user_id: @current_user.id, hold_type: {ids:  hold_type_ids.map(&:to_s) }}
    hold_types.each do |ht|
      params[:hold_type][ht.id.to_s] = {remarks: "Through API", date_and_time: Time.now.to_s}
    end
    params
  end

  def validate_and_modify_params
    internal_orders_params = params.present? ? params[:internal_orders] : []
    # internal_orders_params.is_a?(Hash) rails 3 --> true (beacuse it is using plain hash) and  rails 5 --> false (because it is using ActionController::Parameter obj) that's why we have added internal_orders_params.is_a?(ActionController::Parameters)
    internal_orders_params = [internal_orders_params] if internal_orders_params.is_a?(Hash) || internal_orders_params.is_a?(ActionController::Parameters)
    exception_message("Invalid Data") if internal_orders_params.blank? || !internal_orders_params.is_a?(Array)
    fetch_basic_master_data
    internal_orders_params.each do |io_params|
      validate_and_modify_io_params(io_params)
    end
    internal_orders_params
  end

  def validate_and_modify_io_params(attrs={})
    attrs.values.map! {|value| value.to_s.strip}
    attrs[:customer_id] = get_customer(attrs[:customer_id], attrs[:customer_code], attrs[:customer_name]).try(:id)
    attrs[:invoice_facility_id] = get_facility(attrs[:customer_id], attrs[:invoice_facility_code]).try(:id)
    attrs[:provided_service_id] = get_provided_service_id(attrs[:provided_service_name]).try(:id)
    attrs[:service_category_id] = get_service_category_id(attrs[:service_category_name]).try(:id).presence || ServiceCategory.find_by_name("Transportation").try(:id)
    attrs[:id] = @internal_orders.detect{|_io| _io.customer_id == attrs[:customer_id] && _io.number == attrs[:number]}.try(:id)
    validate_attrs(attrs)
    attrs.delete_if{|k,v| !VALID_ATTRS.include?(k.to_sym)}
  end

  def validate_attrs(attrs)
    errors = []
    errors << "Customer is invalid or blank" if attrs[:customer_id].blank?
    errors << "Invoice Facility is invalid" if attrs[:invoice_facility_id].blank? && (attrs[:invoice_facility_name].present? || attrs[:invoice_facility_code].present?)
    errors << "Provided Service is invalid" if attrs[:provided_service_id].blank? && attrs[:provided_service_name].present?
    errors << "Number is mandatory" if attrs[:number].blank?
    errors << "Start Date is mandatory" if attrs[:start_date].blank?
    errors << "End Date is mandatory" if attrs[:end_date].blank?
    exception_message(errors.join(', ')) if errors.present?
  end

  def get_customer(id, code, name)
    return nil if @customers.blank?
    if id.present?
      @customers.find_by_id(id)
    elsif code.present?
      @customers.detect{|c| c.code.to_s.strip == TranstechHelper.sanitize_str(code)}
    elsif name.present?
      @customers.detect{|c| c.name.to_s.strip == TranstechHelper.sanitize_str(name)}
    else
      nil
    end
  end

  def get_facility(company_id, code)
    return nil if @facilities.blank? || code.blank?
    facilities = @facilities.select{|f| f.company_id == company_id}
    facility = facilities.detect{|f| f.code.to_s.strip == TranstechHelper.sanitize_str(code)}
    return facility
  end

  def get_provided_service_id(ps_name)
    return nil if ps_name.blank?
    _ps = @provided_services.select { |ps| ps.name.match(Regexp.new(TranstechHelper.sanitize_str(ps_name).to_s.strip.gsub(/\s+/, "\\s+"), true)) }
    _ps = _ps.select{|ps| ps.name.downcase == ps_name.try(:downcase)} if _ps.size > 1
    _ps.size == 1 ? _ps.first : nil
  end

  def get_service_category_id(ps_name)
    return nil if ps_name.blank?
    _ps = ServiceCategory.all.select { |ps| ps.name.match(Regexp.new(TranstechHelper.sanitize_str(ps_name).to_s.strip.gsub(/\s+/, "\\s+"), true)) }
    _ps = _ps.select{|ps| ps.name.downcase == ps_name.try(:downcase)} if _ps.size > 1
    _ps.size == 1 ? _ps.first : nil
  end

  def fetch_basic_master_data
    @customers ||= @current_company.primary_customers.select(["companies.id", "companies.name", "companies.code"])
    @facilities ||= Facility.where(company_id: @customers.map(&:id), is_invoice_facility: true).select([:id, :name, :code, :company_id, :accounting_code])
    @provided_services ||= @current_company.provided_services
    @internal_orders ||= @current_company.customer_internal_orders
  end

  def exception_message(message)
    raise APIError.new(message: message, status: APIError::RecordInvalid, code: "API00014")
  end

end
