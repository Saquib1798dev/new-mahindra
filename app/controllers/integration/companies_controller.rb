class Integration::CompaniesController < Integration::IntegrationsController
  #ssl_required  :create
  before_action :authenticate_api_user
  before_action :get_city_param
  before_action :only => [:manage, :create] {|c| c.api_authorize_filter(:execute_company_manage_apis) }

  HOLD_TYPE_INCLUDE_LIST= [:hold_type]

  def manage
    creator_company = @current_user.employed_by
    raise APIError.new(message: "Invalid input", status: APIError::RecordInvalid, code: "API00042") if params[:company].blank?
    customer = get_company(creator_company, params[:company][:id], params[:company][:code], params[:company][:name])

    Company.transaction do
      customer = create_company?(customer) ?
                 create_company(creator_company, params[:company].except(:holds_list, :additional_ref)) : 
                 modify_company(creator_company, customer, params[:company].except(:holds_list, :additional_ref))
      add_hold_types_to_company_or_facility(customer, creator_company, params[:company][:holds_list], false) if customer.present? && params[:company][:holds_list].present?
      add_additional_ref_to_company(customer, params[:company][:additional_ref]) if customer.present? && params[:company][:additional_ref].present?
    end
    raise APIError.new(message: "Unknown error", status: APIError::RecordInvalid, code: "API00045") if customer.blank?
    render_response(out_xml(customer.reload))
  end


  def create
    creator_company = @current_user.employed_by
    raise APIError.new(message: "Invalid input", status: APIError::RecordInvalid, code: "API00042") if params[:company].blank?
    customer = create_company(creator_company, params[:company])
    render_response(out_xml(customer))
  end

  def partners_list
    begin
      unless params[:company_id].present? || params[:code].present?
        render json: { success: false, message: 'company_id and code are required' }, status: :bad_request and return
      end
      partners_company = Company.find_by_id(params[:company_id].to_i)
      render json: { success: false, message: 'Partner company not found' }, status: :not_found and return unless partners_company.present?

      primary_customer_param = params[:code]
      @primary_customer = partners_company.primary_customers.find_by(code: primary_customer_param)
      render json: { success: false, message: 'Primary customer code not found' }, status: :not_found and return unless @primary_customer.present?
      Rails.logger.info("primary partners_list count: #{@primary_customer&.inspect}")
      @secondary_customers = CompanyRelationship.where(vendor_id: @primary_customer.id).map(&:customer).compact.select { |c| [Company::CREATED_STATE, Company::ACTIVE_STATE].map(&:to_s).include?(c.state) }
      # @internal_orders = Contract.where(customer_id: @primary_customer.id).map{|i| i.internal_order}
      @contracts = Contract.where(customer_id: @primary_customer&.id)
      Rails.logger.info("partners_list count: #{@secondary_customers.count}")
      render json: {
        success: true,
        primary_customer_facilities: @primary_customer.facilities.map do |facility|
          {
            name: facility.name,
            code: facility.code,
            state: facility.state,
            pin: facility.pin,
            city: facility.city
          }
        end,
       secondary_partners: @secondary_customers.map do |sc|
          {
            name: sc&.name,
            code: sc&.code,
            facilities: sc.facilities.map do |facility|
              {
                name: facility.name,
                code: facility.code,
                city: facility.city,
                state: facility.state,
                pin: facility.pin
              }
            end
          }
        end,
        contracts: @contracts.map do |contract|
          {
            name: contract&.name,
            internal_order_number: contract&.internal_order&.number,
            created_at: contract&.created_at,
            is_taxable: contract&.is_taxable,
            when_to_invoice: contract&.when_to_invoice,
            when_to_provision: contract&.when_to_provision,
            billing_cycle_period: contract&.billing_cycle_period
          }
        end
      }, status: :ok
      rescue => e
        logger.error "Error fetching partners: #{e.message}"
        render json: { success: false, error: "Something went wrong while fetching partners." }, status: :internal_server_error
      end
  end

  private

  def out_xml(customer)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('company-group', customer.company_groups&.last&.name)
    end
    _additional_ref_procs = Proc.new do |op, rec|
      customer.additional_ref.data.map do |k, v|
        op[:builder].tag!(k.dasherize, v)
      end
    end
    customer.to_xml(only: COMPANY_INCLUDE_LIST, root: 'company', procs: procs, include: {facilities: {only: FACILITY_INCLUDE_LIST, methods: [:facility_category_name], include: {users: {only: USER_INCLUDE_LIST}, holds: {only: [], include: {hold_type: {only: HOLD_TYPE_INCLUDE_LIST}}}}}, holds: {only: [], include: {hold_type: {only: HOLD_TYPE_INCLUDE_LIST}}}, additional_ref: { only: {}, procs: [_additional_ref_procs]}})
  end

  def add_hold_types(company, creator, holds)
    entityable_type = company.class.name == "Shipper" ? company.class.name.classify.constantize.superclass.name : company.class.name
    entity_type = creator.vendors.include?(company) ? VENDOR : CUSTOMER
    hold_types = HoldType.fetch_entity(entity_type)
    hold_type_passed = holds.split(',')
    hold_type_ids = hold_types.where(hold_type: hold_type_passed).pluck('id') 
    raise APIError.new(message: "Invalid Hold Type", status: APIError::RecordInvalid, code: "API00042") if hold_type_passed.size != hold_type_ids.size
    params = {type: entity_type, current_user_id: @current_user.id, hold_type: {ids: (hold_type_ids - company.holds.map(&:hold_type_id)).map(&:to_s)}}
    hold_types.each do |ht|
      params[:hold_type][ht.id.to_s] = {remarks: "Through API", date_and_time: Time.now.to_s}
    end
    Hold.create_hold_details(company,params)
  end

  def get_company(creator_company, company_id, company_code, company_name)
    if company_id.present?
      companies = Company.where(id: company_id).all
    else
      #added strip since leading and trailing spaces were causing company not to be found, causing issues when trying to modify an existing company
      companies = Company.where(name: company_name&.strip)
      companies = company_code.present? ? companies.where(code: company_code&.strip) : companies.where('code is null or code = ?', '')
      companies = companies.all
    end
    companies = filter_by_creator(creator_company, companies)

    if companies.present? && (companies.size > 1 || !valid_company?(creator_company, companies.first))
      raise APIError.new(message: "Invalid company - id: #{company_id} - name: #{company_name} - code: #{company_code}", status: APIError::RecordInvalid, code: "API00041")
    end

    companies.first
  end

  def filter_by_creator(creator_company, companies)
    related_companies = companies.select{|company| company.customers.where(id: creator_company.id).present? || company.vendors.where(id: creator_company.id).present? }.uniq
    related_companies.present? ? related_companies : companies
  end

  def create_company?(company)
    company.blank?
  end

  def add_relationship?(from_company, to_company)
    !vendor_or_customer_of?(from_company, to_company)
  end

  def vendor_or_customer_of?(from_company, to_company)
    from_company.present? && (from_company.vendors.include?(to_company) || from_company.customers.include?(to_company))
  end

  def valid_company?(creator_company, company)
    !creator_company.is_a?(Transtech) || company.try(:shipx_customer?)
  end


=begin
  def create_company(creator_company, company_params)
    company = Shipper.new(sanitize_multi_child_nodes(company_params))
    Shipper.transaction do
      company.facilities.first.is_primary = true
      company.save!
      CompanyRelationship.create!(:customer_id => company.id, :vendor_id => creator_company.try(:id), :is_primary_customer => is_primary_customer)
    end
    company
  end
=end

  def create_company(creator_company, company_params)
    type = company_params[:type].to_s.downcase == 'serviceprovider' ? 'vendor' : 'customer'
    primary_customer_code = (company_params.key?("primary_customer_code") ? company_params["primary_customer_code"] : nil)    
    company_params[:is_secondary] = primary_customer_code.present? ? true : false
    company_params[:company_group_id] = company_params[:company_group].present? ? get_company_group_id(type, company_params[:company_group], creator_company) : nil
    company_params[:company_type] = company_params[:company_type].present? && !primary_customer_code.present? ? get_company_type(company_params[:company_type], creator_company) : nil
    company_params[:default_tds_percentage_id] = CategoryCode.where(category: "TDSPercentage", name: company_params[:default_tds_percentage]).last&.try(:id) if type != "customer" && company_params[:default_tds_percentage].present?
    raise APIError.new(message: "Invalid TDS Percentage", status: APIError::RecordInvalid, code: "API00042") if company_params[:default_tds_percentage].present? && company_params[:default_tds_percentage_id].blank?
    company_params.delete_if{|k,v| (k.to_s == "type" || k.to_s == "primary_customer_code" || k.to_s == "company_group" || k.to_s == "default_tds_percentage")}
    company_params[:facilities_attributes].each do |f| 
      f[:created_through] = THROUGH_API
      f[:parent_company] = creator_company
      f[:facility_category] = f[:facility_category].present? ? get_facility_category(f[:facility_category], creator_company) : nil
      f[:created_for] = get_facility_created_for(type, primary_customer_code)
    end
    if type == "vendor"
       company = create_service_provider(creator_company, company_params)
    else
       company = create_shipper(creator_company, company_params, get_primary_customer(creator_company, primary_customer_code))
    end
    company.facilities.each do |f|
      add_hold_types_to_company_or_facility(f, company, f.holds_list) if f.holds_list.present?
    end
    company
  end

  def create_service_provider(creator_company, company_params)
    company = ServiceProvider.new(sanitize_multi_child_nodes(company_params))
    ServiceProvider.transaction do
      company.parent_company = creator_company
      company.facilities.first.is_primary = true
      company.save!
      create_relationship(creator_company, company, nil, 'vendor')
    end
    company
  end

  def create_shipper(creator_company, company_params, primary_customer)
    company = Shipper.new(sanitize_multi_child_nodes(company_params))
    Shipper.transaction do
      company.parent_company = creator_company
      state = City.where(name: company_params["facilities_attributes"][0]["city"]).last.try(:state)
      company.facilities.first.state = state
      company.facilities.first.is_primary = true
      company.save!
      create_relationship(creator_company, company, primary_customer, 'customer')
    end
    company
  end

  def get_company_group_id(type, company_group_params, current_company)
    
    return nil if company_group_params.blank? || (company_group_params.is_a?(Hash) && company_group_params.all?{|k,v| v.blank?})
    name =  company_group_params.is_a?(Hash) ? company_group_params[:name] : company_group_params 
    description = company_group_params.is_a?(Hash) ? company_group_params[:description].presence || "" : ""
    create_new_company_group = company_group_params.is_a?(Hash)  && company_group_params[:create_new_company_group].present? && ['y', 'true', 'yes'].include?(company_group_params[:create_new_company_group].to_s.try(:strip).try(:downcase)) ? true : false
    raise APIError.new(message: "Company group name is required", status: APIError::RecordInvalid, code: "API00048") unless name.present?
    company_group = CompanyGroup.where(company_type: [type, nil, ""], holder_id: current_company.id, name: name).first
    raise APIError.new(message: "Invalid Company Group: #{name}", status: APIError::RecordInvalid, code: "API00048") unless company_group.present? || create_new_company_group
    raise APIError.new(message: "Company group name:#{name} is already taken. Please retry with another name.", status: APIError::RecordInvalid, code: "API00048" ) if create_new_company_group && company_group.present?
    return company_group&.id if company_group.present? && !create_new_company_group
    if create_new_company_group
      company_group_attrs = {"name"=> name, "description"=> description, "holder_id"=>current_company.id}
      company_group = CompanyGroup.new(company_group_attrs)
      if company_group.save
        return company_group&.id
      else
        raise APIError.new(message: "Could not create Company Group: #{name}", status: APIError::RecordInvalid, code: "API00048")
      end
    end
  end

  def get_company_type(type, current_company)
    company_type = current_company.get_company_types.detect{|tt| tt.downcase == type.downcase}
    raise APIError.new(message: "Invalid Company Type", status: APIError::RecordInvalid, code: "API00048") unless company_type.present?
    company_type
  end

  def create_relationship(creator_company, company, primary_customer, type)
    if creator_company.is_a?(Transtech)
      ShipxCustomer.create!(:company_id => company.id)
      notify_user_login(company)
    elsif type == 'vendor'
      creator_company.vendor_relationships.create!(vendor_id: company.id, is_primary_customer: true)
      company.customers.reload
      company.primary_customers.reload
    else
      if primary_customer.present? && primary_customer.id != creator_company.id
        create_secondary_relationship(primary_customer, company) if add_relationship?(company, primary_customer)
        create_secondary_relationship(creator_company, company) if add_relationship?(company, creator_company)
      else
        if add_relationship?(company, creator_company)
          creator_company.shipx_customer? ? create_primary_relationship(creator_company, company) : create_secondary_relationship(creator_company, company)
        end

        if !creator_company.shipx_customer? && creator_company.is_a?(Shipper)
          creator_company.vendors.select(&:shipx_customer?).each do |shipx_cust|
            create_secondary_relationship(shipx_cust, company) if add_relationship?(company, shipx_cust)
          end
        end
      end
      company.vendors.reload
    end
  end

  #add holds for facility
  def add_hold_types_to_company_or_facility(object, creator, holds, _create = true)
    if object.is_a?(Company)
      entity_type = creator.vendors.include?(object) ? VENDOR : CUSTOMER
    else
      entity_type = HoldType::ENTITY_TYPE['Branch/Facilities']
    end
    hold_types = HoldType.fetch_entity(entity_type)

    holds[:hold] = [holds[:hold]]
    holds[:hold] = holds[:hold].flatten.select {|h| h[:hold_state] } if _create
    hold_type_passed = holds[:hold].flatten.map {|v| v[:hold_type]}
    params = adding_params(hold_type_passed,entity_type,hold_types)
    if _create
      Hold.create_hold_details(object,params,false)
    else
      params_for_create = {}
      params_for_remove = {}

      holds[:hold].flatten.each do |h|
        if h[:hold_state]
          hold_type_passed = holds[:hold].flatten.select {|h| h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_create = adding_params(hold_type_passed,entity_type,hold_types)
          params_for_create[:hold_type][:ids] = params_for_create[:hold_type][:ids] - object.holds.map(&:hold_type_id).map(&:to_s)
        else
          hold_type_passed = holds[:hold].flatten.select {|h| !h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_remove = adding_params(hold_type_passed,entity_type,hold_types)
          #params_for_remove[:hold_type][:ids] = object.holds.map(&:hold_type_id).map(&:to_s) - params_for_remove[:hold_type][:ids]
          params_for_remove[:hold] = {}
          object.holds.each do |f|
            params_for_remove[:hold]["#{f.hold_type_id}"] = f.id
          end
        end
      end
      Hold.create_hold_details(object,params_for_create,false) if params_for_create.present?
      Hold.remove_hold_details(object,params_for_remove,false) if params_for_remove[:hold].present?
    end
  end

  def add_additional_ref_to_company(entity, data)
    additional_ref = entity.additional_ref
    additional_ref = entity.build_additional_ref_for_company unless additional_ref.present?
    additional_ref.current_user_id = @current_user.try(:id)
    data.map do |k,v|
      data[k] = v.join(',') if v.kind_of?(Array)
    end
    additional_ref.data = data
    additional_ref.save!
  end

  def adding_params(hold_type_passed,entity_type,hold_types)
    hold_type_ids = hold_types.where(hold_type: hold_type_passed).pluck('id')
    raise APIError.new(message: "Invalid Hold Type", status: APIError::RecordInvalid, code: "API00042") if hold_type_passed.size != hold_type_ids.size
    params = {type: entity_type, current_user_id: @current_user.id, hold_type: {ids:  hold_type_ids.map(&:to_s) }}
    hold_types.each do |ht|
      params[:hold_type][ht.id.to_s] = {remarks: "Through API", date_and_time: Time.now.to_s}
    end
    params
  end


  #while creating service provider or shipper, sending login detail to users.
  def notify_user_login(company)
    user = company.users.first
    if user.present? && user.email.present?
      user.generate_password
      user.save!
      env = AppRequestConcern.env_url_keyword || Rails.env
      if company.is_a?(ServiceProvider)
        if SidekiqWorker.is_worker_active?(ServiceProviderActivatedWorker)
          Rails.logger.info("Integration::CompaniesController---notify_user_login---ServiceProviderActivatedWorker---")
          ServiceProviderActivatedWorker.perform_in(10.seconds, user.id, user.password, env)
        else
          Rails.logger.info("Integration::CompaniesController---notify_user_login---DelayedJob---")
          NotificationMailer.delay.service_provider_activated(user, user.password, env)
        end
      else
        if SidekiqWorker.is_worker_active?(ShipperActivatedWorker)
          Rails.logger.info("Integration::CompaniesController---notify_user_login---ShipperActivatedWorker---")
          ShipperActivatedWorker.perform_async(user.id, user.password, env)
        else
          Rails.logger.info("Integration::CompaniesController---notify_user_login---DelayedJob---")
          NotificationMailer.delay.shipper_activated(user, user.password, env)
        end
      end
    end
  end

  def get_primary_customer(creator_company, primary_customer_code)
    return nil if creator_company.is_a?(Transtech) || primary_customer_code.blank? ||
                    creator_company.is_a?(Shipper) || !creator_company.shipx_customer?

    #fetching primary customer of current logged in user company, match with code
    primary_customers = creator_company.primary_customers.select{|customer| customer.code == primary_customer_code}
    raise APIError.new(message: "Invalid Primary Customer Code: #{primary_customer_code}", status: APIError::RecordInvalid, code: "API00049") if primary_customers.count > 1
    raise APIError.new(message: "Invalid Primary Customer Code: #{primary_customer_code}", status: APIError::RecordInvalid, code: "API00048") unless primary_customers.present?
    primary_customers.last
  end

  def modify_company(creator_company, customer, company_params)
    type = company_params[:type].to_s.downcase == 'serviceprovider' ? 'vendor' : 'customer'
    primary_customer_code = (company_params.key?("primary_customer_code") ? company_params["primary_customer_code"] : nil)
    company_group_id = company_params[:company_group].present? ? get_company_group_id(type, company_params[:company_group], creator_company) : nil
    company_type = company_params[:company_type].present? && !primary_customer_code.present? ? get_company_type(company_params[:company_type], creator_company) : nil
    company_params[:default_tds_percentage_id] = CategoryCode.where(category: "TDSPercentage", name: company_params[:default_tds_percentage]).last&.try(:id) if type != "customer" && company_params[:default_tds_percentage].present?
    raise APIError.new(message: "Invalid TDS Percentage", status: APIError::RecordInvalid, code: "API00042") if company_params[:default_tds_percentage].present? && company_params[:default_tds_percentage_id].blank?
    company_params.delete_if{|k,v| (k.to_s == "type" || k.to_s == "primary_customer_code" || k.to_s == "company_group" || k.to_s == "default_tds_percentage")}
    primary_customer = get_primary_customer(creator_company, primary_customer_code)
    validate_customer_relationship(creator_company, primary_customer, customer) if !creator_company.is_a?(Transtech) && type == 'customer'
    mod_params = sanitize_multi_child_nodes(company_params)
    facilities_attributes = mod_params[:facilities_attributes].presence || []
    facilities_attributes.each do |facility_attrs|
      facility_attrs[:created_for] = creator_company.shipx_customer_company_relation(customer)
      create_or_modify_facility(creator_company, customer, facility_attrs)
    end
    company_params[:company_group_id] = company_group_id
    company_params[:company_type] = company_type
    company_params.delete(:name) unless company_params[:name].present?
    customer.update_attributes!(company_params.reject { |k, v| [:facilities_attributes, :id].include?(k.to_sym) })
    
    if add_relationship?(customer, creator_company)
      create_relationship(creator_company, customer, primary_customer, type)
    elsif primary_customer.present? && add_relationship?(primary_customer, customer)
      create_secondary_relationship(primary_customer, customer)
    end
    customer
  end

  def get_facility_created_for(type, primary_customer_code)
    if type == "vendor"
      "vendor"
    elsif primary_customer_code.present?
      "secondary_customer"
    else
      "primary_customer"
    end
  end

  def create_secondary_relationship(from_company, to_company)
    from_company.customer_relationships.create!(customer_id: to_company.id, is_primary_customer: false)
  end

  def create_primary_relationship(from_company, to_company)
    from_company.customer_relationships.create!(customer_id: to_company.id, is_primary_customer: true)
  end

  def validate_customer_relationship(creator_company, primary_customer, customer)
    return unless creator_company.shipx_customer?
    is_primary_customer = creator_company.primary_customers.find{|record| record.id == customer.id}

    # if new company is primary, primary_customer_code should be blanks or primary customer should be same as customer
    raise APIError.new(message: "Customer #{customer.try(:name)} is already a primary customer", status: APIError::RecordInvalid, code: "API00048") if is_primary_customer && primary_customer.present? && primary_customer.id != customer.try(:id)

    unless is_primary_customer
      # if customer is secondary, primary customer should be passed
      raise APIError.new(message: "Primary customer required for secondary customer changes", status: APIError::RecordInvalid, code: "API00048") if primary_customer.blank?
      # if primary_customer and customer are releated, customer should be secondary customer of primary_customer
      raise APIError.new(message: "Primary customer #{primary_customer.name} is unrelated to #{customer.name}", status: APIError::RecordInvalid, code: "API00048") if vendor_or_customer_of?(customer, primary_customer) && primary_customer.customers.where(id: customer.try(:id)).blank?
    end
  end

  def create_or_modify_facility(creator_company, customer, facility_params)
    facility = get_facility(customer, facility_params['id'], facility_params['code'], facility_params['name'])
    if facility.blank?
      facility_params[:facility_category] = facility_params[:facility_category].present? ? get_facility_category(facility_params[:facility_category], creator_company) : nil
      if facility_params[:state].nil? && facility_params["city"].present?
        city = City.find_by(name: facility_params["city"])
        facility_params["state"] = city&.state
      end
      status, error, facility, user = creator_company.add_facility_user_and_relationship(facility_params, customer, CUSTOMER, from_api=true)
      add_hold_types_to_company_or_facility(facility, creator_company, facility_params[:holds_list]) if facility.present? && facility_params[:holds_list].present? && status
      raise APIError.new(message: error, status: APIError::RecordInvalid, code: "API00043") unless status
    else
      (facility_params[:users_attributes].presence || []).each do |user_attrs|
         create_or_modify_user(creator_company, customer, facility, user_attrs)
      end
       facility_params[:updated_through] = THROUGH_API
       # facility_params[:state] = State.get_state_name(facility_params[:state]).presence || facility_params[:state] if facility_params[:state].present?
       if facility_params["city"].present?
        city = City.where(name: facility_params["city"]).last
        facility_params["state"] = city&.state
      end
       facility_params[:city] = City.get_city_by_alias(facility_params[:city], facility_params[:state]).presence || facility_params[:city] if facility_params[:city].present?
      facility_params.delete(:name) unless facility_params[:name].present?
      facility_params[:facility_category] = facility_params[:facility_category].present? ? get_facility_category(facility_params[:facility_category], creator_company) : nil
      facility.update_attributes!(facility_params.reject { |k, v| [:users_attributes, :id].include?(k.to_sym) })
      add_hold_types_to_company_or_facility(facility, creator_company, facility_params[:holds_list],false) if facility.present? && facility_params[:holds_list].present?
    end
  end

  def get_city_param
    fac_params = params[:company].try(:[], :facilities_attributes)
  end

  def get_facility(customer, facility_id, facility_code, facility_name)
    return unless customer.present?

    Rails.logger.info("get_facility: #{customer.inspect}, #{facility_id}")
    if facility_id.present?
      facility = customer.facilities.find_by_id(facility_id)
      raise APIError.new(message: "Invalid facility #{facility_id}", status: APIError::RecordInvalid, code: "API00044") if facility.blank?
    else
      facilities = customer.facilities.where(name: facility_name&.strip)
      facility   = facility_code.present? && facilities.present? ?
                    facilities.find_by_code(facility_code) : facilities.where("code = '' or code is null").first
    end
    # if facility.blank? && facility_code.present? && facility_name.present?
    #   raise APIError.new(message: "Invalid facility - id: #{facility_id} - name: #{facility_name} - code: #{facility_code}", status: APIError::RecordInvalid, code: "API00041")
    # end

    facility
  end

  def create_or_modify_user(creator_company, customer, facility, user_params)
    user = get_user(customer, user_params)
    if user.blank?
      user = User.create!(user_params.merge(facility_id: facility.id))
    else
      user.facility_users.create!(facility_id: facility.id) unless user.facility_ids.include?(facility.id)
      user.update_attributes!(user_params.reject { |k, v| [:id].include?(k.to_sym) })
    end
  end

  def get_user(customer, user_params)
    return unless customer.present?
    if user_params[:id].present?
      user = customer.users.find_by_id(user_params[:id])
      raise APIError.new(message: "Invalid user #{user_params[:id]}", status: APIError::RecordInvalid, code: "API00044") if user.blank?
    elsif user_params[:email].present?
      user = customer.users.find_by_email(user_params[:email])
    elsif user_params[:mobile_number].present?
      user = customer.users.find_by_mobile_number(TranstechHelper.normalize_phone(user_params[:mobile_number]))
    end

    user
  end

  def get_facility_category(category_name, creator_company)
    return if category_name.blank?
    cc = CategoryCode.code_objects_for(FACILITY, creator_company.try(:id)).detect{|cc| cc.name.upcase == category_name.upcase }
    raise APIError.new(message: "Invalid facility Category #{category_name}", status: APIError::RecordInvalid, code: "API00044") if cc.blank?
    cc
  end
end
