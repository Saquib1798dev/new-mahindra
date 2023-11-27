class AutoCompletesController < DesktopController
  before_filter :login_required
  before_filter :only => [:city, :city_with_state, :consignment_company_name, :consignment_product_name, :contract_lanes, :driver,
                          :partner_name, :pin, :vehicle, :vehicles, :auto_complete_customer_facilities, :lane_service_providers]  {|c| c.authorize_filter(nil, skip_check=true)}
  protect_from_forgery

  def consignment_company_name
    ship_from_or_to = params[:type].presence.try(:to_sym) || :ship_from
    primary_service_provider_id = params[:primary_service_provider_id].presence
    shipper_id = params[:shipper_id].presence
    company = (shipper_id && Company.find_by_id(shipper_id)) || (primary_service_provider_id && Company.find_by_id(primary_service_provider_id)) || current_company

    company_group_id = params[:company_group_id].presence
    suggested_facilities = company.find_customer_facilities_like(params[:term], ship_from_or_to, true, [current_company.id], company_group_id)
    primary_customer_ids = company_group_id.blank? ? current_company.primary_customer_ids : []

    render json: suggested_facilities[0..75].map { |f| f.autocomplete_data(primary_customer_ids.include?(f.company_id), true) }
  end

  def primary_customer_branches
    suggested_facilities = current_company.primary_customer_facilities_like(params[:term])
    render json: suggested_facilities[0..75].map { |f| { id: "Facility|#{f.id}", value: f.full_name_with_code} }
  end

  def vendor_branches
    suggested_facilities = current_company.find_vendor_facilities_like(params[:term])
    render json: suggested_facilities[0..75].map { |f| { id: "Facility|#{f.id}", value: f.full_name_with_code} }
  end

  def customer_company_name_list
    all_customer_ids = current_company.all_customer_company_ids(true) + current_company.hub_companies.map(&:id)
    companies_list = Company.where(:id => all_customer_ids).where('companies.name LIKE ?', "#{params[:term]}%")
    render json: companies_list.map(&:autocomplete_data)
  end

  def company_facilities_with_gst
    company = params[:shipper_id].present? ? get_shipper(params[:shipper_id]) : params[:service_provider_id].present? ? get_service_provider(params[:service_provider_id]) : []
    if company.present?
      suggested_facilities = company.facilities.select(&:is_invoice_facility?)
      render json: suggested_facilities.map { |f| [id: f.id, name: f.gst_no .present? ?  "#{f.company_name}:#{f.name}, #{f.city},#{f.state}(#{f.code})--#{f.gst_no}" : "#{f.company_name}:#{f.name}, #{f.city},#{f.state}(#{f.code})" ]}
    else
      render :nothing => true, :status => 200
    end
  end

  def customer_and_vendor_branch_list
    customer = params[:customer_id].present? ? get_shipper(params[:customer_id]) : nil
    vendor = params[:vendor_id].present? ? get_service_provider(params[:vendor_id]) : nil
    if customer.present? && vendor.present?
      suggested_facilities = Facility.where(company_id: [customer.id, vendor.id])
      render json: suggested_facilities.map { |f| [id: f.id, name: f.gst_no .present? ?  "#{f.company_name}:#{f.name}, #{f.city},#{f.state}(#{f.code})--#{f.gst_no}" : "#{f.company_name}:#{f.name}, #{f.city},#{f.state}(#{f.code})" ]}
    else
      render :nothing => true, :status => 200
    end
  end

  def pin
    render json: PinCode.find_like(params[:term], current_company.country_codes, params[:state], sanitize_state=true).map(&:autocomplete_data)
  end

  def pincode_with_city
    render json: PinCode.find_like(params[:term], current_company.country_codes, params[:state], sanitize_state=true).map(&:autocomplete_pc_data)
  end

  def consignment_product_name
    product_name = params[:term].presence
    consignor_company = get_company(params[:consignor_company_id], params[:consignor_address_id])
    consignee_company = get_company(params[:consignee_company_id], params[:consignee_address_id])
    shipper   = get_company(params[:shipper_id], nil)
    service_provider = get_company(params[:service_provider_id],nil) if params[:service_provider_id].present?
    companies = [consignor_company, consignee_company, shipper, service_provider].compact.presence || [current_company, Company.transtech]
    # product_lookup([consignor_company, consignee_company, current_company], product_name)
    product_lookup(companies, product_name, [current_company, Company.transtech], params[:pso_id].presence)
  end

  def company_facilities
    company = params[:shipper_id].present? ? get_shipper(params[:shipper_id]) : params[:service_provider_id].present? ? get_service_provider(params[:service_provider_id]) : []
    if company.present?
      suggested_facilities = company.facilities
      render json: suggested_facilities.map { |f| [id: f.id, name: "#{f.name}, #{f.city},#{f.state}" ]}
    else
      render :nothing => true, :status => 200
    end
  end

  def contract_lanes
    if params[:contract_id].present? and params[:term].length > 2
      contract = Contract.find(params[:contract_id])
      lanes = contract.possible_lane_service_list(params[:type],params[:term],20)
      render json: lanes.map{|l| {label: l.lane_service_name,id: l.id} }
    else
      render :nothing => true, :status => 200
    end
  end

  def product_name
    product_name = params[:term].presence
    manufacturer_company = get_company(params[:manufacturer_id], nil)
    product_lookup([manufacturer_company], product_name)
  end

  def city
    city = params[:term]
    state = params[:state]
    cities = City.find_like(city, current_company.country_codes, state)
    render json: cities.map(&:autocomplete_data)
  end

  def state
    param = params[:term]
    states = State.where("name like ? ","%#{param}%")
    render json: states.map{|st| {label: st.name,id: st.id} }
  end

  def city_with_state
    city = params[:term]
    state = params[:state]
    cities = City.find_like(city, current_company.country_codes, state)
    render json: cities.map(&:autocomplete_cs_data)
  end

  def waypoint
    waypoint_name = params[:term].presence
    waypoints = Waypoint.find_like(waypoint_name)
    render json: waypoints.map(&:autocomplete_data)
  end

  def origin_input
    consignor_company_id = params[:consignor_company_id].presence
    input = params[:term]
    cities = consignor_company_id.blank? ? City.find_like(input, current_company.country_codes) : []
    consignor_company = current_company.customers.find_by_id(consignor_company_id) if consignor_company_id
    addresses =  consignor_company.present? ? consignor_company.find_ship_from_facilities_like(input) : []
    suggested_addresses_and_cities = addresses + cities
    render json: suggested_addresses_and_cities.map{ |f| { id: f.id, state: f.state, label: f.print_name, value: f.print_name, type: class_name_constant(f), pincode: pincode(f) } }
  end

  def destination_input
    consignee_company_id = params[:consignee_company_id]
    input = params[:term]
    cities    =  consignee_company_id.blank? ? City.find_like(input, current_company.country_codes) : []
    consignee_company = current_company.customers.find_by_id(consignee_company_id)
    addresses =  consignee_company.present? ?  consignee_company.find_ship_to_facilities_like(input) : []
    suggested_addresses_and_cities = addresses + cities
    render json: suggested_addresses_and_cities.map{ |f| { id: f.id, state: f.state, label: f.print_name, value: f.print_name, type: class_name_constant(f), pincode: pincode(f) } }
  end

  def driver
    if (!params[:term].is_numeric? && params[:term].length > 3) || (params[:term].length > 6 && params[:term].is_numeric?)
      suggested_drivers = Driver.where("company_id is null")
      driver_facility_ids = Driver.driver_facility_ids(params[:requestable_type], params[:requestable_id], current_user).presence || []
      if driver_facility_ids.compact.present?
        driver_facility_ids = driver_facility_ids.compact.uniq
        suggested_drivers = suggested_drivers.where('not exists (select 1 from subscribed_drivers where driver_id = drivers.id and company_id = ?) OR exists (select 1 from subscribed_drivers where driver_id = drivers.id and company_id = ? and (facility_id is NULL or facility_id in (?)))', current_company.id, current_company.id, driver_facility_ids)
      end
      suggested_drivers = params[:term].is_numeric? ? suggested_drivers.where("mobile_number LIKE ?", "%#{params[:term]}%").all :
                                                      suggested_drivers.where("name LIKE ?", "#{params[:term]}%").order('name').last(100)
      render json: suggested_drivers.map(&:autocomplete_data)
    else
      render nothing: true, status: 200
    end
  end

  def customer_name
    customer_name = params[:term]
    params[:division] = params[:division].presence || "Primary"
    if customer_name.present? && customer_name.length > 2
      suggested_companies = current_company.find_customers_like(customer_name, params[:division])
      render json: suggested_companies.map { |c| { id: c.id, label: c.name_with_code, name: c.name_with_code } }
    else
      render :nothing => true, :status => 200
    end
  end

  def secondary_facility_name
    facility_name = params[:term]
    if facility_name.present? && facility_name.length > 2
      suggested_companies = current_company.find_secondary_facility_like(facility_name)
      render json: suggested_companies.map { |c| { id: c.last, label: c.first, name: c.first } }
    else
      render :nothing => true, :status => 200
    end
  end

  def vendor_name
    vendor_name = params[:term]
    if vendor_name.present? && vendor_name.length > 2
      suggested_companies = current_company.find_vendors_like(vendor_name)
      render json: suggested_companies.map { |c| { id: c.id, label: display_company_contact_detail(c), name: c.name, provided_service_options: provided_service_options_for(c) } }
    else
      render :nothing => true, :status => 200
    end
  end

   def vendor_contract_list
    customer_name = params[:term]
    if customer_name.present? && customer_name.length > 2
      suggested_companies_and_contracts = current_company.vendor_contract_list_for(customer_name)
      render json: suggested_companies_and_contracts.map { |c| { id: c.id, label: display_contract_detail(c) , name: c.name , vendor_id: c.vendor_id} }
    else
      render :nothing => true, :status => 200
    end
  end

  def customer_contract_list
    customer_name = params[:term]
    if customer_name.present? && customer_name.length > 2
      suggested_companies_and_contracts = current_company.customer_contract_list_for(customer_name)
      render json: suggested_companies_and_contracts.map { |c| { id: c.id, label: display_customer_contract_detail(c), name: c.name , customer_id: c.customer_id } }
    else
      render :nothing => true, :status => 200
    end
  end

  def mediated_customer_name
    customer_name = params[:term]
    if customer_name.present? && customer_name.length > 2
      suggested_companies = current_company.find_mediated_customers_like(customer_name)
      render json: suggested_companies.map { |c| { id: c.last, label: c.first, name: c.first } }
    else
      render :nothing => true, :status => 200
    end
  end

  def facility_name
    service_provider = get_service_provider(params[:service_provider_id])
    alternate_company_ids = [params[:vendor_id], params[:customer_id]].flatten.select(&:present?).map(&:to_i)
    if service_provider.present?
      suggested_facilities = params[:type]=='lane_stops' ? service_provider.find_sp_facilities(params[:term], alternate_company_ids) :
                                                           service_provider.find_all_facilities_like(params[:term])
                                                                 
      render json: suggested_facilities.map{|f| f.autocomplete_data(false, true)}
    else
      render :nothing => true, :status => 200
    end
  end

  def partner_name
    partner_type = case params[:partner]
                   when CUSTOMER then CUSTOMER
                   when HUB_COMPANY then HUB_COMPANY
                   else VENDOR
                   end
    company_name = params[:term]
    if company_name.present?
      companies = Company.find_like(company_name, partner_type)
      render json: companies.map { |c| { id: c.id,code:c.code,cst_number: c.cst_number, label: "#{c.name} (#{c.code}, #{c.cst_number})", name: c.name }}
    else
      render :nothing => true, :status => 200
    end
  end

  def primary_customer
    shipper_name = params[:term]
    if shipper_name.present? && shipper_name.length > 2
      customers = current_company.primary_customers.select{|pc| pc.name.downcase.starts_with?(CGI.unescape(shipper_name).downcase)}
      render json: customers.map { |c| { id: c.id, label: c.name, name: c.name }}
    else
      render :nothing => true, :status => 200
    end
  end

  def primary_customer_facility_name
    company_name = params[:term]
    if company_name.present? && company_name.length > 2
      suggested_facilities = current_company.find_primary_customer_facilities_like(company_name)
      render json: suggested_facilities.map(&:autocomplete_data)
    else
      render :nothing => true, :status => 200
    end
  end

  def customers
    company_name = params[:term]
    if company_name.present? && company_name.length > 2

      suggested_companies = current_company.customers_like(company_name)
      render json: suggested_companies.map { |c| { id: c.id,code:c.code,cst_number: c.cst_number, label: "#{c.name} (#{c.code}, #{c.cst_number})", name: c.name }}
    else
      render :nothing => true, :status => 200
    end
  end

  def customer_facility_name
    shipper = get_shipper(params[:shipper_id])
    if shipper.present?
      suggested_facilities = shipper.find_customer_facilities(params[:term], true)
      render json: suggested_facilities.map { |f| { id: f.id, label: f.full_name, name: f.name }}
    else
      render :nothing => true, :status => 200
    end
  end

  def vehicle
    if params[:term].present? && params[:term].size > 5
      @vehicle = Vehicle.find_by_registration_number(Vehicle.sanitize(params[:term]))
      if @vehicle.present?
        render json: [@vehicle.autocomplete_data]
        return
      end
    end
    render nothing: true, status: 200
  end

  def vehicles_list
    if params[:term].present? && params[:term].size > 3
      @vehicle = Vehicle.where("registration_number like ?","%#{Vehicle.sanitize(params[:term])}%")
      if @vehicle.present?
        render json: @vehicle.map{ |vehicle| vehicle.autocomplete_data }
        return
      end
    end
    render nothing: true, status: 200
  end

  def operation_lane_list
    service_provider = get_service_provider(params[:service_provider_id])
    lane_name = params[:term]
    if service_provider.present? && lane_name.present? && lane_name.length > 3
      suggested_lanes = service_provider.operation_lane_list_like(lane_name)
      render json: suggested_lanes.map{ |l| {:id => l.id, :label => l.name, :value => l.name}}
    else
      render :nothing => true, :status => 200
    end
  end

  def contract_lane_list
    service_provider = get_service_provider(params[:service_provider_id])
    lane_name = params[:term]
    if service_provider.present? && lane_name.present? && lane_name.length > 3
      suggested_lanes = service_provider.contract_lane_list_like(lane_name)
      render json: suggested_lanes.map{ |l| {:id => l.id, :label => l.name, :value => l.name}}
    else
      render :nothing => true, :status => 200
    end
  end

  def all_company_list
    company_name = params[:term]
    companies_list = current_company.company_name_list_like(company_name)
    render json: companies_list.map(&:autocomplete_data)
  end 

  def get_transporter_with_request
    sp_name = params[:term]
    request = Request.find_by_id(params[:request_id])
    if sp_name.present? && request.present? && sp_name.length > 2
      transporter_list = request.transport_order.get_alternate_vendors(params[:term])
      render json: transporter_list.map{ |t| {:id => t.id, :label => display_company_contact_detail(t), :value => t.name}}
    else
      render :nothing => true, :status => 200
    end
  end

  def user_customer_facilities
    facilities = current_user.find_primary_customer_facilities_like(params[:term], hold_check=true)
    render json: facilities.map { |f| { id: f.id, label: f.full_name, value: f.full_name } }
  end

  def lane_service_providers
    lane = current_company.lanes.find_by_id(params[:lane_id]) if params[:lane_id].present?
    service_providers = lane.present? ? lane.find_service_providers_like(params[:term]) : nil
    if service_providers.present?
      render json: service_providers.map { |f| {id: f.id, label: f.name, value: f.name} }
    else
      render :nothing => true, :status => 200
    end
  end

  def customer_or_vendor_name
    name = params[:term]
    if name.present? && name.length > 2
      suggested_companies = []
      if current_company.name.to_s.downcase.include?(name.downcase) ||
          current_company.code.to_s.downcase.include?(name.downcase)
        suggested_companies += [current_company] 
      end
      suggested_companies += current_company.find_customers_like(name, 'Primary')
      suggested_companies += current_company.find_vendors_like(name)
      render json: suggested_companies.compact.uniq.map(&:autocomplete_data)
    else
      render :nothing => true, :status => 200
    end
  end

  private
    def product_lookup(companies, product_name, alternate_companies=[], pso_id=nil)
      companies = companies.compact.uniq.presence
      if companies && product_name && product_name.length > 2
        products = Product.find_products_like(companies, product_name)
        if products.blank? && alternate_companies.present?
          products = Product.find_products_like(alternate_companies, product_name)
          products = products.joins(:product_services).where("service_products.grouping_type = 'ProvidedServiceOption' AND service_products.grouping_id = ?", pso_id) if pso_id.present?
        end
        
        render json: products.map { |p| p.autocomplete_data(current_company.id) }
      else
        render nothing: true, status: 200
      end
    end

    def get_company(company_id, facility_id)
      (company_id.presence && Company.find_by_id(company_id)) ||
          (facility_id.presence && Facility.find_by_id(facility_id).try(:company))
    end

    def display_company_contact_detail(company)
      return nil if company.blank?
      str = company.name
      str += " - #{company.code}" if company.code.present?
      str += "\n (#{company.primary_user.try(:contact_details)})"
      str
    end

    def display_contract_detail(contract)
      return nil if contract.blank?
      str = contract.try(:vendor).code.present? ?  "\n #{contract.try(:vendor_name)}(#{contract.vendor.code})-" : "\n #{contract.try(:vendor_name)}-"
      str += contract.name
      str += "\n (#{contract.service.try(:name)})"
      str += "(expired)" unless contract.active?
      str
    end

    def display_customer_contract_detail(contract)
      return nil if contract.blank?
      str = contract.try(:customer).code.present? ?  "\n #{contract.try(:customer_name)}(#{contract.customer.code})-"  : "\n #{contract.try(:customer_name)}-"
      str += contract.name
      str += "\n (#{contract.service.try(:name)})"
      str += "(expired)" unless contract.active?
      str
    end

    def pincode(facility_or_city)
      if class_name_constant(facility_or_city) == 'FACILITY'
        a = facility_or_city
        "#{a.address_line3} [#{a.pin}]"
      else
        ""
      end
    end

    def class_name_constant(object)
      object.class.name.upcase
    end

    def provided_service_options_for(company)
      company.all_provided_service_options_for.map { |pso| "#{pso.name}**#{pso.id}|#{pso.service_category_type}|#{pso.is_full_load_service?}" }.join('^^')
    end

    def get_service_provider(service_provider_id)
      service_provider_id = service_provider_id.try(:to_i).presence || current_company.id
      if service_provider_id == current_company.id && current_company.is_a?(ServiceProvider)
        service_provider = current_company
      else
        service_provider = current_company.vendors.find_by_id(service_provider_id)
      end
      return service_provider
    end

    def get_shipper(shipper_id)
      return nil if shipper_id.blank?
      shipper_id = shipper_id.try(:to_i).presence || current_company.id
      shipper = (shipper_id == current_company.id) ? current_company : current_company.customers.find_by_id(shipper_id)
    end
end

