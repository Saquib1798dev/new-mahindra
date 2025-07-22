class BaseImport

=begin
  valid fields are specified in the hash as column_name => column_options.

  column_options supported
  :title => string. the title for the column in input file (in underscroe style). if omitted, column_name is assumed as title
  :cname => Actual column name on the model
  :type => Override the database type. Should pass for non-db attributes
  :mandatory => boolean. if the input file should have a value for this field
  :primary => boolean. if the value in this column constitute the primary key for checking if record already exists
  :modifier => proc. the inputs are importer object, value of column value (from input file), and hash of all values for the row from input file
  :line => indicates it is a line level entity field. Supports only one entity(e.g: lr_contents for lr). Anything not marked as line is "header" level
  :accumulate => In case of header & lines, whether to conctaenate/add up the header fields across multiple rows
  :submodel => string. name of association for child model. suppots multilevel e.g.:facilities/user, support multiple objects of same submodel
                e.g.: if two users to be created it can be 'user|1' and 'user|2'. Index starts from 1
  :sub_primary => boolean. indicates if the field is part of prirmary key for the submodel. only applicable for line fields
=end
  FIELDS = Hash.new

=begin
  :model => model of the primary object
  :dbaction => create/update/create_or_update if an existing object needs to be changed
  :type => transaction/master/config. master/config can be done only by admin users
  :save_method => method to call on object for saving the record. By default save! but can be overridden
  :custom_update_action => Instead of makimg a model and calling method, call custom update action
  :dynamic_fields  => whether import supports dynamic fields
=end
  CONFIG = Hash.new

  attr_reader   :errors
  attr_accessor :service_provider

  def initialize(file_uploader, document)
    @file_uploader = file_uploader
    @document = document
  end

  def valid?
    @errors = []
    @errors << "Required fields are missing : #{missing_titles.join(', ')}" if missing_titles.present?
    @errors.blank?
  end

  def process_document(live_run=true, current_user, service_provider_id)
    stamp_user(current_user)
    @service_provider = ServiceProvider.find_by_id(service_provider_id) if service_provider_id.present?
    tail_flush = false
    processed_rows = []
    incoming_rows = []
    import_action = @file_uploader.try(:action)
    first_data_row.upto(last_row) do |row_num|
      incoming_row = get_row(row_num)
      processed_row = process_row(incoming_row)
      next if processed_row.blank?
 
      if ["Create Customer/Facility", "Create Service Provider/Facility"].include?(import_action)
        processed_row["creator"] = current_user.id
        create_customer_or_facility(processed_row, incoming_row, import_action,current_user) if processed_row.present?
      elsif import_action == "Transit Update"
        sp_id = service_provider_id
        transit_update_by_file_upload(processed_row, incoming_row, import_action, sp_id, current_user.id) if processed_row.present?
      else
        tail_flush = true
        if entity_change?(processed_rows.first, processed_row)
          flush_entity(processed_rows, incoming_rows, live_run)
          processed_rows = []
          incoming_rows = []
        end
        processed_rows << processed_row
        incoming_rows << incoming_row
      end
    end
    flush_entity(processed_rows, incoming_rows, live_run) if tail_flush
    unstamp_user
  end

  def group_process_document(live_run = true, current_user, service_provider_id)
    stamp_user(current_user)
    @service_provider = ServiceProvider.find_by_id(service_provider_id) if service_provider_id.present?
    import_action = @file_uploader.try(:action)
    @spreadsheet = @document
    tail_flush = false
    processed_rows = []
    incoming_rows = []
    Rails.logger.info "Sheet names: #{@spreadsheet.sheets.inspect}"
    raise "Spreadsheet not loaded" unless @spreadsheet
    # Iterate through each sheet
    @spreadsheet.sheets.each do |sheet_name|
      @spreadsheet.default_sheet = sheet_name  # Set the active sheet
      Rails.logger.info "Processing Sheet: #{sheet_name}, Rows: #{@spreadsheet.first_row} to #{@spreadsheet.last_row}"
      @document = @spreadsheet  # Update @document to reflect the active sheet

      Rails.logger.info "first_data_row: #{first_data_row}, last_row: #{last_row}"
      
      # Loop through rows of the current sheet
      first_data_row.upto(last_row) do |row_num|
        if sheet_name.eql? "CompanyGroup"
          incoming_row = get_row(row_num)
          processed_row = process_row(incoming_row, sheet_name)
        else
          incoming_row = get_row(row_num)
          processed_row = process_row(incoming_row)
        end
        next if processed_row.blank?
        
        Rails.logger.info "Import Action: #{import_action}"
        
        # Handle import action logic
        if ["Create Customer/Facility", "Create Service Provider/Facility"].include?(import_action)
          processed_row["creator"] = current_user.id
          create_customer_or_facility(processed_row, incoming_row, import_action, current_user)
        elsif import_action == "Transit Update"
          sp_id = service_provider_id
          transit_update_by_file_upload(processed_row, incoming_row, import_action, sp_id, current_user.id)
        else
          Rails.logger.info "Row ##{row_num}: #{incoming_row.inspect}"
          # Flush processed rows when entity change is detected
          if processed_rows.any? && entity_change?(processed_rows.first, processed_row)
            flush_entity(processed_rows, incoming_rows, live_run, sheet_name)
            processed_rows = []
            incoming_rows = []
            tail_flush = false
          end

          processed_rows << processed_row
          incoming_rows << incoming_row
        end
      end
      Rails.logger.info "flush_entity #: #{sheet_name}"
      # ✅ After processing all rows of the current sheet, flush the remaining rows
      flush_entity(processed_rows, incoming_rows, live_run, sheet_name) if processed_rows.any?
      processed_rows = []
      incoming_rows = []
    end

    # Final flush if there's any remaining data to be processed
    flush_entity(processed_rows, incoming_rows, live_run, sheet_name) if processed_rows.any?

    unstamp_user
  end

  #START of Transit Update by Upload

  def transit_update_by_file_upload(data, incoming_rows, import_action, sp_id, current_user_id)
    begin
      raise 'invalid LR' if data['LR'].to_s.blank?
      raise 'Event not defined/blank' if !['VEHICLE_REACHED', 'VEHICLE_LEFT', 'IN_TRANSIT','REACHED_DESTINATION'].include?(data['event'])
      @consignment = TransportOrder.where(number: data['LR'].to_s).
                                    where("state='dispatched' OR state='created'").
                                    where(service_provider_id: sp_id.to_i).compact.try(:first)
      if @consignment.is_a?(Challan)
        @consignment = @consignment.master_lr
        raise 'Consignment is invalid.' if @consignment.blank?
      end
      if @consignment.present?
        transit_date_and_time = Time.zone.parse(time_zonify(data['transit_date_and_time']))
        Lr.transaction do
          attrs = { "event_master_record_id"=>EventMasterRecord.find_by_entity_type_and_name(@consignment.class.name, data['event']).try(:id),
                    "location_type"=>"city",
                    "event_location"=> data['in_transit_location'],
                    "occurred_at"=> transit_date_and_time,
                    "description" => data['notes'].present? ? data['notes'] : '',
                    "creator_id"=>current_user_id,
                    "updater_id"=>current_user_id}
          @consignment.events.create!(attrs).save
          @consignment.update_vehicle_arrived_at_destination_at(transit_date_and_time) if data['event'] == 'REACHED_DESTINATION'
        end
      else
        raise 'Consignment invalid or delivered.'
      end
    rescue Exception => e
      data_object = build_data_object([data])
      primary_str = "Consignment Number=#{data['consignment#']} | Consignment invalid or delivered"
      @file_uploader.record_error(title_fields, e, [incoming_rows], data_object, primary_str)
    ensure
      @file_uploader.record_process_complete(title_fields)
    end
  end

  #START of Customer/Facility import

  def create_customer_or_facility(data, incoming_rows, import_action,current_user = nil)
    begin
      Lr.transaction do
        if import_action == "Create Customer/Facility"
          create_or_update_customer(data,current_user)
        else
          create_or_update_vendor(data,current_user)
        end
      end
    rescue Exception => e
      data_object = build_data_object([data])
      primary_str = "Company Name=#{data["name"]} | Company Code=#{data["code"]}"
      @file_uploader.record_error(title_fields, e, [incoming_rows], data_object, primary_str)
    ensure
      @file_uploader.record_process_complete(title_fields)
    end
  end

  def normalize_email(email)
    return nil if email.try(:strip).blank?
    email.strip.match(/[A-Z0-9._%-]+@([A-Z0-9-]+\.)+[A-Z]{2,4}/i).try(:[], 0)
  end

  def normalize_name(name)
    if name.present?
      name.gsub(/^\s+/, '').gsub(/\s+$/, '').split(/\s+/).map { |w| w.downcase == 'and' ? w.downcase : w.capitalize }.join(' ')
    end
  end

  def normalize_phone(number)
    return nil unless number.present?
    TranstechHelper.normalize_phone(TranstechHelper.sanitize_xlsx_str(number))
  end

  def create_or_update_customer(data,current_user = nil)
    customer = get_company(:shipper, normalize_name(data["name"]), data["code"])
    data["company_group"] = data["company_group"].present? ? get_company_group_id(CUSTOMER,data["company_group"], current_user.employed_by) : nil if data.keys.include?('company_group')
    data["company_type"] = data["company_type"].present? && !shipper_id.present? ? get_company_type(data["company_type"], current_user.employed_by) : nil if data.keys.include?('company_type')
    customer = customer.present? ? modify_company(data, customer) : create_shipper(data)
    create_company_relationships(customer.id, data["primary_vendor"], data["secondary_vendor"])
    add_facility_and_user(customer, data , current_user)
    add_or_remove_holds(customer, current_user, data, CUSTOMER) if data['company_holds'].present? || data['remove_company_holds'].present?
  end

  def create_or_update_vendor(data, current_user = nil)
    vendor = get_company(:service_provider, normalize_name(data["name"]), data["code"])
    raise APIError.new(message: "Invalid Service Option(s)", status: APIError::RecordInvalid) if data["no_of_services"].present? && data["no_of_services"] != data["provided_service_options"].values.flatten.size
    data["company_group"] = data["company_group"].present? ? get_company_group_id(VENDOR, data["company_group"], current_user.employed_by) : nil if data.keys.include?('company_group')
    data["company_type"] = data["company_type"].present? ? get_company_type(data["company_type"], current_user.employed_by) : nil if data.keys.include?('company_type')
    vendor = vendor.present? ? modify_company(data, vendor) : create_service_provider(data)
    create_company_relationships_for_vendor(vendor.id, data["primary_vendor"], data["secondary_vendor"]) if current_user.employed_by != vendor
    add_facility_and_user(vendor, data , current_user)
    add_or_remove_holds(vendor, current_user, data, VENDOR) if data['company_holds'].present? || data['remove_company_holds'].present?
    if data["provided_service_options"].present?
      data["provided_service_options"].each do |ps,pso|
        @provided_service = (vendor.provided_services.present? && vendor.provided_services.where(service_id: ps.service_id).try(:last).presence) ||
                            vendor.provided_services.new(service_id: ps.service_id) 
        custom_name = ps&.service&.is_supplementary_service? ? @provided_service.name : nil 
        pso.each do |op|
          @provided_service.provided_service_options.build(service_option_id: op.service_option_id, custom_name: custom_name) unless @provided_service.try(:id).present? &&
          @provided_service.provided_service_options.where(service_option_id: op.service_option_id).present?
        end
        if @provided_service.new_record? && ps.service.is_supplementary_service?
          @provided_service.provided_to_customer = true
          @provided_service.billed_to_customer = true 
        end
        @provided_service.save
      end 
    end
    vendor.build_full_type_serviced_states if ["Y", "YES"].include?(data['serviced_states'].to_s.upcase) #not done only facility city
    vendor.build_serviced_truck_categories if ["Y", "YES"].include?(data['subscribed_truck_categories'].to_s.upcase)
    flag = vendor.save!
    vendor.approve! if flag && vendor.created?
  end

  def add_or_remove_holds(model, current_user, data, entity_type)
    if data['company_holds'].present? || data["facility_holds"].present?
      holds =  model.is_a?(Facility) ? data["facility_holds"] : data["company_holds"]
      unless holds.blank?
        params = add_hold_params(entity_type,holds,current_user,model)
        Hold.create_hold_details(model,params)
      end
    end
    if data['remove_company_holds'].present? || data["remove_facility_holds"].present?
      holds =  model.is_a?(Facility) ? data["remove_facility_holds"] : data["remove_company_holds"]
      unless holds.blank?
        params = remove_hold_params(entity_type,holds,current_user,model)
        Hold.remove_hold_details(model,params,false)
      end
    end
  end

  def add_hold_params(entity_type,str_hold_types,current_user,model)
    hold_type_passed = str_hold_types.split(',').map(&:strip).compact.uniq
    hold_types = HoldType.fetch_entity(entity_type).where(hold_type: hold_type_passed).all    
    hold_type_ids = hold_types.map(&:id)
    raise APIError.new(message: "Invalid Hold Type", status: APIError::RecordInvalid, code: "API00042") if hold_type_passed.size != hold_type_ids.size
    params = {type: entity_type, current_user_id: current_user.id, hold_type: {ids: hold_type_ids.map(&:to_s) }}
    hold_types.each do |ht|
      params[:hold_type][ht.id.to_s] = {remarks: "Through Import", date_and_time: Time.now.to_s}
    end
    params[:hold_type][:ids] = params[:hold_type][:ids] - model.holds.map(&:hold_type_id).map(&:to_s)
    params
  end

  def remove_hold_params(entity_type,str_hold_types,current_user,model)
    hold_type_passed = str_hold_types.split(',').map(&:strip).compact.uniq
    rem_hold_types = HoldType.fetch_entity(entity_type).where(hold_type: hold_type_passed).all
    rem_hold_type_ids = rem_hold_types.map(&:id)
    raise APIError.new(message: "Invalid Hold Type", status: APIError::RecordInvalid, code: "API00042") if hold_type_passed.size != rem_hold_type_ids.size
    params = {type: entity_type, current_user_id: current_user.id, hold_type: {ids: rem_hold_type_ids}, hold: {}}
    time = Time.current.to_s
    rem_hold_type_ids.each do |ht_id|
      _hold = model.holds.detect { |h| h.hold_type_id == ht_id }
      next unless _hold.present?
      params[:hold_type][ht_id.to_s] = {remarks: "Through Import", date_and_time: time }
      params[:hold][ht_id.to_s] = _hold.id
    end
    params
  end

  def get_company(type, name, code)
    klass = type == :service_provider ? ServiceProvider : Company
    companies = klass.where(name: name)
    company = code.present? ? companies.detect { |c| c.code.to_s.downcase == code.downcase } : companies.detect { |c| c.code.blank? }
    company
  end

  def get_company_group_id(type, name, current_company_id)
    company_group = CompanyGroup.where(company_type: [type,nil,""], holder_id: current_company_id, name: name).first
    raise APIError.new(message: "Invalid Company Group", status: APIError::RecordInvalid, code: "API00042") unless company_group.present?
    company_group&.id
  end

  def get_company_type(type, current_company)
    company_type = current_company.get_company_types.detect{|tt| tt.downcase == type.downcase}
    raise APIError.new(message: "Invalid Company Type", status: APIError::RecordInvalid, code: "API00042") unless company_type.present?
    company_type
  end

  def get_tds_percentage(data)
    tds_percentage_id = CategoryCode.where(category: "TDSPercentage", name: data["default_tds_percentage_id"]).last&.try(:id)
    raise APIError.new(message: "Invalid TDS Percentage", status: APIError::RecordInvalid, code: "API00042") if data["default_tds_percentage_id"].present? && tds_percentage_id.blank?
    return tds_percentage_id
  end

  def create_shipper(data)
    create_company(data, Shipper)
  end

  def create_service_provider(data)
    create_company(data, ServiceProvider)
  end

  def create_company(data, model)
    model.create!(get_company_attr(data))
  end

  def modify_company(data, company)
    company.update_attributes!(get_company_attr(data))
    company
  end

  def get_company_attr(data)
    Hash.new.tap do |hash|
      hash[:name] = data["name"]
      # hash[:cst_number] = data[:cst_number]
      hash[:frequency_of_shipping] = "Occasionally"
      hash[:code] = data["code"] if data.keys.include?("code")
      hash[:parent_company] = User.find(data["creator"]).employed_by
      hash[:company_ref1] = data["company_ref1"] if data.keys.include?("company_ref1")
      hash[:company_ref2] = data["company_ref2"] if data.keys.include?("company_ref2")
      hash[:company_ref3] = data["company_ref3"] if data.keys.include?("company_ref3")
      hash[:is_secondary] = data["secondary_vendor"].present? ? true : false
      hash[:payment_terms] = data["payment_terms"] if data.keys.include?("payment_terms")
      hash[:parent_company] = creator_company
      hash[:company_group_id] = data["company_group"] if data.keys.include?("company_group")
      hash[:company_type] = data["company_type"] if data.keys.include?("company_type")
      hash[:default_tds_percentage_id] = get_tds_percentage(data) if data.keys.include?("default_tds_percentage_id") && data["company_type"].present? && data["company_type"].upcase != "SHIPPER" && data["default_tds_percentage_id"].present?
    end
  end

  def add_facility_and_user(customer, data , current_user = nil)
    user = get_user_for_company(customer, data)
    add_facility_to_company(customer, user, data, current_user)
  end

  def get_user_for_company(company, data)
    user = User.find_by_email(data["user_email"]) if data["user_email"].present?
    if user.present? && user.company_id != company.id
      raise "User with the same Email Id already present in another company."
    else
      user = company.users.find_by_mobile_number(normalize_phone(data["mobile_number"])) if !user && data["mobile_number"].present?
      user = company.users.create!(get_user_attr(data)) unless user
      user
    end
  end

  def get_user_attr(data)
    Hash.new.tap do |hash|
      hash[:name] = data["user_name"]
      hash[:mobile_number] = normalize_phone(data["mobile_number"])
      hash[:creator_id] = data["creator"]
      hash[:updater_id] = data["creator"]
      hash[:email] = randomize_email_if_exists(data["user_email"])
    end
  end

  def randomize_email_if_exists(email)
    return email unless email.presence && User.find_by_email(email)
    return randomize_email(email)
  end

  def randomize_email(email)
    return email unless email.present?
    name, domain = email.split('@')
    name += '_' + rand(1000000).to_s
    [name, domain].join('@')
  end

  def add_facility_to_company(company, user, data, current_user = nil)
    facility = nil
    if data["facility_code"].present?
       facility = company.facilities.find_by_code(data["facility_code"]) 
    elsif data["facility_name"].present?
       facility = company.facilities.find_by_name(data["facility_name"])
    end
    validate_city_and_state(data["city"], data["state"]) if data["city"].present? && data["state"].present?
    set_and_validate_facility_category_id(data, company) if data["facility_category"].present?
    set_and_validate_inventory_facility_id(data, current_user) if data["inventory_facility_id"].present?
    set_and_validate_parent_facility_id(data, company, facility) if data["parent_facility_id"].present?
    set_and_validate_area_office_facility_id(data, company) if data["area_office_facility_id"].present?
    set_and_validate_regional_office_facility_id(data, company) if data["regional_office_facility_id"].present?
    if facility.blank?
      facility = company.facilities.create!(get_facility_attr(company, user, data, current_user))
    else
      valid_attributes = get_valid_attributes_to_update_existing_facility(data, company)
      facility.update_attributes!(valid_attributes)
    end
    add_or_remove_holds(facility, current_user, data, HoldType::ENTITY_TYPE['Branch/Facilities']) if data["remove_facility_holds"].present? || data["facility_holds"].present?
    if user.present?
      user.update_attributes!(facility_id: facility.id) unless user.facility_id.present?
      facility.facility_users.create!(user_id: user.id) unless facility.facility_users.where(user_id: user.id).present?
    end
    facility
  end

  def get_valid_attributes_to_update_existing_facility(data, company)
    Hash.new.tap do |attrs|
      attrs[:code] = data["facility_code"] if data["facility_code"].present?
      attrs[:name] = data["facility_name"] if data["facility_name"].present?
      attrs[:phone_number] = normalize_phone(data["phone"]) if data["phone"].present?
      attrs[:tin] = data["tin"] if data["pin"].present?
      attrs[:gst_no] = data["gst_no"] if data["gst_no"].present?
      attrs[:is_invoice_facility] = data["is_invoice_facility"].present? ? (['y','yes','true'].include?(data["is_invoice_facility"].to_s.try(:downcase)) ? true : false) : false
      attrs[:payment_terms] = data["facility_payment_terms"] if attrs[:is_invoice_facility]
      attrs[:parent_company] = creator_company
      attrs[:updated_through] = THROUGH_IMPORT
      [:address_line1, :address_line2, :address_line3].each do |attr|
        attrs[attr] = data[attr.to_s].try(:strip)
      end

      [:city, :state, :pin, :attr_lat, :attr_lng].each do |attr|
        attrs[attr] = data[attr.to_s] if data[attr.to_s].present?
      end
      attrs[:facility_category_id] = data['facility_category_id'] if data['facility_category_id'].present?
      attrs[:is_ship_from_address] = ['y', 'yes','true'].include?(data["is_ship_from_address"].to_s.try(:downcase)) if data["is_ship_from_address"].present?
      attrs[:is_ship_to_address] =  ['y', 'yes','true'].include?(data["is_ship_to_address"].to_s.try(:downcase)) if data["is_ship_to_address"].present?
      attrs[:inventory_facility_id] = data["inventory_facility_id"].presence if data.keys.include?('inventory_facility_id')
      attrs[:parent_facility_id] = data["parent_facility_id"].presence if data.keys.include?('parent_facility_id')
      attrs[:area_office_facility_id] = data["area_office_facility_id"].presence if data.keys.include?('area_office_facility_id')
      attrs[:regional_office_facility_id] = data["regional_office_facility_id"].presence if data.keys.include?('regional_office_facility_id')
      attrs[:track_inventory] = data["track_inventory"].present? ? (['y','yes','true'].include?(data["track_inventory"].to_s.try(:downcase)) ? true : false) : false
      attrs[:track_inventory_by_location] = data["track_inventory_by_location"].present? ? (['y','yes','true'].include?(data["track_inventory_by_location"].to_s.try(:downcase)) ? true : false) : false
      attrs[:manual_gate_check_in_mandatory] = data["manual_gate_check_in_mandatory"].present? ? (['y','yes','true'].include?(data["manual_gate_check_in_mandatory"].to_s.try(:downcase)) ? true : false) : false
      attrs[:manual_gate_check_out_mandatory] = data["manual_gate_check_out_mandatory"].present? ? (['y','yes','true'].include?(data["manual_gate_check_out_mandatory"].to_s.try(:downcase)) ? true : false) : false
      attrs[:allow_vehicles_not_assigned_to_trip] = data["allow_vehicles_not_assigned_to_trip"].present? ? (['y','yes','true'].include?(data["allow_vehicles_not_assigned_to_trip"].to_s.try(:downcase)) ? true : false) : false
      attrs[:allow_users_to_reject_gate_check_in] = data["allow_users_to_reject_gate_check_in"].present? ? (['y','yes','true'].include?(data["allow_users_to_reject_gate_check_in"].to_s.try(:downcase)) ? true : false) : false
      attrs[:is_sez] = data["is_sez"].present? ? (['y','yes','true'].include?(data["is_sez"].to_s.try(:downcase)) ? true : false) : false
      attrs[:created_for] = creator_company.shipx_customer_company_relation(company)
    end
  end

  def validate_city_and_state(city, state)
    selected_cities = City.where(name: city.downcase)
    selected_cities = CityAlias.where(alias: city) if selected_cities.blank?
    if selected_cities.present? && selected_cities.collect{|a| a.state.downcase}.compact.uniq.include?(state.downcase)
      return true
    else
      raise "City state combination(#{city}, #{state}) invalid."
    end
  end

  def get_facility_attr(company, user, data , current_user = nil)
    Hash.new.tap do |hash|
      hash[:name] = data["facility_name"]
      hash[:creator_id] = data["creator"]
      hash[:updater_id] = data["creator"]
      hash[:is_ship_from_address] = data["is_ship_from_address"].present? ? (['y', 'yes','true'].include?(data["is_ship_from_address"].to_s.try(:downcase)) ? true : false) : true
      hash[:is_ship_to_address] = data["is_ship_to_address"].present? ? (['y', 'yes','true'].include?(data["is_ship_to_address"].to_s.try(:downcase)) ?  true : false) : true
      # hash[:tin] = data[:tin]
      hash[:phone_number] = normalize_phone(data["phone"])
      hash[:code] = data["facility_code"]
      hash[:is_primary] = company.try(:facilities).blank?
      hash[:primary_user_id] = user.try(:id)
      hash[:city] = City.get_city_by_alias(data["city"],data["state"]) if data["city"].present? && data["state"].present?
      hash[:facility_ref1] = data["facility_ref1"]
      hash[:facility_ref2] = data["facility_ref2"]
      hash[:facility_ref3] = data["facility_ref3"]
      hash[:is_invoice_facility] = data["is_invoice_facility"].present? ? (['y','yes','true'].include?(data["is_invoice_facility"].to_s.try(:downcase)) ? true : false) : false
      hash[:payment_terms] = data["facility_payment_terms"] if hash[:is_invoice_facility]
      hash[:inventory_facility_id] = data["inventory_facility_id"].presence
      hash[:parent_facility_id] = data["parent_facility_id"].presence
      hash[:area_office_facility_id] = data["area_office_facility_id"].presence
      hash[:regional_office_facility_id] = data["regional_office_facility_id"].presence
      [:state, :pin, :address_line1, :address_line2, :address_line3, :attr_lat, :attr_lng].each do |attr|
       hash[attr] = data[attr.to_s] if data[attr.to_s].present?
      end
      hash[:created_through] = THROUGH_IMPORT
      hash[:tin] = data["tin"]
      hash[:gst_no] = data["gst_no"]
      hash[:facility_category_id] = data["facility_category_id"].presence
      hash[:parent_company] = creator_company
      hash[:track_inventory] = data["track_inventory"].present? ? (['y','yes','true'].include?(data["track_inventory"].to_s.try(:downcase)) ? true : false) : false
      hash[:track_inventory_by_location] = data["track_inventory_by_location"].present? ? (['y','yes','true'].include?(data["track_inventory_by_location"].to_s.try(:downcase)) ? true : false) : false
      hash[:manual_gate_check_in_mandatory] = data["manual_gate_check_in_mandatory"].present? ? (['y','yes','true'].include?(data["manual_gate_check_in_mandatory"].to_s.try(:downcase)) ? true : false) : false
      hash[:manual_gate_check_out_mandatory] = data["manual_gate_check_out_mandatory"].present? ? (['y','yes','true'].include?(data["manual_gate_check_out_mandatory"].to_s.try(:downcase)) ? true : false) : false
      hash[:allow_vehicles_not_assigned_to_trip] = data["allow_vehicles_not_assigned_to_trip"].present? ? (['y','yes','true'].include?(data["allow_vehicles_not_assigned_to_trip"].to_s.try(:downcase)) ? true : false) : false
      hash[:allow_users_to_reject_gate_check_in] = data["allow_users_to_reject_gate_check_in"].present? ? (['y','yes','true'].include?(data["allow_users_to_reject_gate_check_in"].to_s.try(:downcase)) ? true : false) : false
      hash[:is_sez] = data["is_sez"].present? ? (['y','yes','true'].include?(data["is_sez"].to_s.try(:downcase)) ? true : false) : false
      hash[:created_for] = creator_company.shipx_customer_company_relation(company)
    end
  end

  def create_company_relationships(customer_id, primary_vendor_id, secondary_vendor_id)
    # Check if customer_id and primary_vendor_id are the same
    if customer_id == primary_vendor_id
      raise ArgumentError, 'customer_id and primary_vendor_id cannot be the same'
    end
    company_relationship = CompanyRelationship.find_by_customer_id_and_vendor_id(customer_id, primary_vendor_id)
    if company_relationship.blank?
      CompanyRelationship.create!(customer_id: customer_id, vendor_id: primary_vendor_id, is_primary_customer: true)
    end

    unless secondary_vendor_id.blank?
      if customer_id == secondary_vendor_id
        raise ArgumentError, 'customer_id and secondary_vendor_id cannot be the same'
      end
      company_relationship = CompanyRelationship.find_by_customer_id_and_vendor_id(customer_id, secondary_vendor_id)
      if company_relationship.blank?
        CompanyRelationship.create!(customer_id: customer_id, vendor_id: secondary_vendor_id, is_primary_customer: false)
      end
    end
  end

  def create_company_relationships_for_vendor(vendor_id, primary_vendor_id, secondary_vendor_id)
    # Check if primary_vendor_id and vendor_id are the same
    if primary_vendor_id == vendor_id
      raise ArgumentError, 'primary_vendor_id and vendor_id cannot be the same'
    end
    company_relationship = CompanyRelationship.find_by_customer_id_and_vendor_id(primary_vendor_id, vendor_id)
    if company_relationship.blank?
      CompanyRelationship.create!(customer_id: primary_vendor_id, vendor_id: vendor_id, is_primary_customer: true)
    end
  end

  #End of Customer/Facility import

  #delegated to file uploader
  def shipper_id
    @file_uploader.try(:shipper_id)
  end

  def translation_header
    @file_uploader.try(:import_translation_header)
  end

  def self.fixed_column_titles
    title_with_fields = self::FIELDS.select{|key,val| val[:title].present? }
    title_with_fields.map{ |key,val| [val[:title].titleize,key] }
  end

  def self.column_titles
    fixed_column_titles
  end

  def shipper
    @file_uploader.try(:shipper)
  end

  def creator_company_id
    creator_company.try(:id)
  end

  def creator_company
    @file_uploader.creator_company
  end

  def sanitize_xlsx_str(str)
    ##xls puts .0 if numeric value
    str.present? && str.is_a?(String) ? str.strip.gsub(/\.0$/, "") : str
  end

  def get_city_name(city,state)
    return City.get_city_by_alias(sanitize_xlsx_str(city),sanitize_xlsx_str(state))
  end

  def set_and_validate_facility_category_id(data, company)
    fcat = data['facility_category'].to_s
    return if fcat.blank?
    data["facility_category_id"] = CategoryCode.code_objects_for(FACILITY, company.try(:id)).detect{ |cc| cc.name.to_s.upcase == fcat.upcase }.try(:id)
    raise "Invalid Facility Category" if data["facility_category_id"].blank?
  end

  def set_and_validate_inventory_facility_id(data, current_user)
    ifc = data['inventory_facility_id'].to_s
    return if ifc.blank?
    data["inventory_facility_id"] = current_user.employed_by.facilities.find_by_code(ifc).try(:id)
    raise "Invalid Inventory Facility" if data["inventory_facility_id"].blank?
  end

  def set_and_validate_area_office_facility_id(data, company)
    afc = data['area_office_facility_id'].to_s
    return if afc.blank?
    return if !company.shipx_customer?
    data["area_office_facility_id"] = company.facilities.find_by_code(afc).try(:id)
    raise "Invalid Area Office Facility" if data["area_office_facility_id"].blank?
  end

  def set_and_validate_regional_office_facility_id(data, company)
    rfc = data['regional_office_facility_id'].to_s
    return if rfc.blank?
    return if !company.shipx_customer?
    data["regional_office_facility_id"] = company.facilities.find_by_code(rfc).try(:id)
    raise "Invalid Regional Office Facility" if data["regional_office_facility_id"].blank?
  end

  def set_and_validate_parent_facility_id(data, company, facility)
    pfc = data['parent_facility_id'].to_s
    return if pfc.blank?
    data["parent_facility_id"] = facility.present? ? company.facilities.where('id != ? and code = ?', facility&.id, data["parent_facility_id"]).first&.id : company.facilities.where('code = ?', data["parent_facility_id"]).first&.id
    raise "Invalid Parent Facility" if data["parent_facility_id"].blank?
  end

  def time_zonify(str)
    #Hach: remove +00:00 time offset assuming it should be local
    return str unless str.is_a?(String)
    str.strip.gsub(/[+-][0]+:[0]+[:0]*$/, '')
  end

  def document_file_name
    @file_uploader.document_file_name
  end

  def file_upload_user_id
    @file_uploader.creator_id
  end

  def unit_and_total_charge(description, charge)
    if charge.present? && description.present? && ChargeHelperMethods.is_penalty?(description)
      unit_charge = charge.to_f.abs
      [unit_charge, -1 * unit_charge]
    else
        [charge, charge]
    end
  end

  private
  # config related
  def config
    self.class::CONFIG || CONFIG
  end

  def model
    config[:model]
  end

  def db_action_type
    config[:dbaction] || :create
  end

  def save_method
    config[:save_method] || :save!
  end

  def dynamic_fields?
    config[:dynamic_fields].present?
  end

  def custom_update_action
    config[:custom_update_action] || nil
  end

  def custom_update_action?
    custom_update_action.present?
  end

  def row_modifiers
    config[:row_modifiers].presence || []
  end

  # getting data from document
  def title_row_num
    @document && @document.first_row || 1
  end

  def first_data_row
    title_row_num + 1
  end

  def last_row
    @document && @document.last_row || 0
  end

  def get_row(row_num)
    @document && @document.row(row_num) || []
  end

  def title_fields
    @title_fields ||= get_row(title_row_num).map(&:to_s).map(&:sanitize!).to_a.map(&:to_s).map(&:titleize)
  end

  # fields and subsets
  def fields
    self.class::FIELDS || FIELDS
  end

  def header_fields
    @header_fields ||= fields.select { |name, ops| header_field?(name) }
  end

  def primary_fields
    @primary_fields ||= header_fields.select { |name, ops| primary_field?(name) }
  end

  def line_fields
    @line_fields ||= fields.select { |name, ops| line_field?(name) }
  end

  def submodel_primary_keys
    return @submodel_primary_keys unless @submodel_primary_keys.nil?
    @submodel_primary_keys = {}
    line_fields.each do |name, ops|
      _sub = submodel(name)
      next if _sub.blank? || !submodel_primary_key?(name)
      @submodel_primary_keys[_sub] ||= []
      @submodel_primary_keys[_sub] << name
    end
    @submodel_primary_keys
  end

  def field_names
    @field_names ||= fields.keys
  end  

  def group_field_names
    @group_field_names ||= (self.class::GROUP_FIELDS || FIELDS).keys
  end

  def actual_title(name)
    return nil unless self.class::GROUP_FIELDS[name.to_s]

    title = self.class::GROUP_FIELDS[name.to_s][:title]
    # Insert space before each capital letter
    formatted_title = title.gsub(/([A-Z])/, ' \1').strip
    formatted_title.squeeze(' ') # remove double spaces if any
  end

  def header_field_names
    @header_field_names ||= header_fields.keys
  end

  def primary_field_names
    @primary_field_names ||= primary_fields.keys
  end

  def line_field_names
    @line_field_names ||= line_fields.keys
  end

  def mandatory_titles
    @mandatory_titles ||= field_names.map { |name| title(name).titleize if mandatory_field?(name) && default_column_value(name).blank? }.compact
  end

  def fixed_titles
    @fixed_titles ||= field_names.map { |name| title(name) }
  end

  # field properties
  def mandatory_field?(field_name)
    field_property(field_name, :mandatory).present?
  end

  def primary_field?(field_name)
    field_property(field_name, :primary).present?
  end

  def header_field?(field_name)
    !line_field?(field_name)
  end

  def line_field?(field_name)
    field_property(field_name, :line).present?
  end

  def accumulate_field?(field_name)
    field_property(field_name, :accumulate).present?
  end

  def accumulate_header_field?(field_name)
    header_field?(field_name) && accumulate_field?(field_name)
  end

  def unique_header_field?(field_name)
    header_field?(field_name) && !accumulate_field?(field_name)
  end

  def submodel_primary_key?(field_name)
    field_property(field_name, :sub_primary).present?
  end

  def title(field_name)
    alternate_column(field_name) || (field_property(field_name, :title).presence || field_name).titleize
  end

  def modifier(field_name)
    field_property(field_name, :modifier).presence
  end

  def submodel(field_name)
    field_property(field_name, :submodel).presence
  end

  def column_name(field_name)
    field_property(field_name, :cname).presence || field_name
  end

  def overridden_column_type(field_name)
    field_property(field_name, :type).presence ||
      dynamic_field_type(field_name).presence
  end

  def dynamic_field_type(field_name)
    return nil unless dynamic_fields?
    dynamic_titles.include?(field_name) ? :string : nil
  end

  def field_property(field_name, property_name)
    fields[field_name].try(:[], property_name)
  end

  def column_type(field_name)
    @column_types ||= Hash.new { |hash, key| hash[key] = column_type_for(key) }
    @column_types[field_name]
  end

  def column_type_for(field_name)
    return overridden_column_type(field_name) if overridden_column_type(field_name).present?
    _submodel = submodel(field_name).split("/").last.gsub(%r/\|.*$/, "") if submodel(field_name).present? #gets the last model without the index
    klass = (_submodel.blank?) ? model : model.reflect_on_association(_submodel.to_sym).class_name.constantize
    column_info = klass.columns_hash[column_name(field_name)] if klass.present? and klass.respond_to?('columns_hash')
    column_type = column_info.type if column_info.present?
    column_type
  end

  # others
  def missing_titles
    mandatory_titles - title_fields
  end

  def dynamic_titles
    dynamic_fields? ? (title_fields - fixed_titles) : []
  end

  def error_column_index
    @error_column_index ||= index_of(FileUpload::SHIPX_ERROR_TITLE)
  end

  def index_of(name)
    Rails.logger.info "Logger 3 => index_of title_fields #{title_fields.inspect}"
    title_fields.index(name.titleize)
  end

  def group_index_of(name)
    group_title_fields = self.class::GROUP_FIELDS.values.map { |field| field[:title] }
    Rails.logger.info "Logger 3 => index_of title_fields #{group_title_fields.inspect} ---#{name} ----#{group_title_fields.index(name.titleize)}"
    group_title_fields.index(name.titleize)
  end

  def field_name_for(title)
    return title unless translation_header.present?
    translation_header.import_translation_details.detect{|tl| tl.field_value.to_s&.titleize&.downcase == title.to_s&.titleize.downcase && tl.field_type == ImportTranslationDetail::ALTERNATE }.try(:field) || title
  end

  def alternate_column(name)
    return unless translation_header.present?
    translation_header.import_translation_details.detect{|tl| tl.field == name && tl.field_type == ImportTranslationDetail::ALTERNATE }.try(:field_value)
  end

  def default_column_value(name)
    return unless translation_header.present?
    tr_row = translation_header.import_translation_details.detect{|tl| tl.field == name && tl.field_type == ImportTranslationDetail::DEFAULT }.try(:field_value)
    if tr_row.try(:downcase) == ImportTranslationDetail::CURRENT_TIME
      return Time.current
    else
      return tr_row
    end
  end

  # def process_row(row, sheet_name = nil)
  #   return unless row_needs_processing?(row)
  #   row.delete_at(error_column_index) if error_column_index.present? #remove error data
  #   Hash.new.tap do |hash|
  #     field_names.each do |name|
  #       index = index_of(title(name))
  #       hash[name] = row[index].to_s.sanitize! if index.present?
  #       translation_value = default_column_value(name)
  #       hash[name] = translation_value if translation_value.to_s.present?
  #     end

  #     field_names.each do |name|
  #       hash[name] =  modifier(name).call(self, hash[name], hash) if modifier(name) #key logic in modifiers
  #     end

  #     if dynamic_fields?
  #       dynamic_titles.each do |title|
  #         next if title.blank?
  #         index = index_of(title)
  #         name = field_name_for(title)
  #         hash[name] = row[index].to_s.sanitize! if index.present?
  #         title = self.field_name_for_description(title).presence || title if translation_header.try(:import_type) == "Reconciliation"
  #         translation_value = default_column_value(title)
  #         hash[name] = translation_value if translation_value.to_s.present?
  #       end
  #     end

  #     row_modifiers.each do |_modifier|
  #       _modifier.call(self, hash)
  #     end
  #   end
  # end

  def process_row(row, sheet_name = nil)
    @document.default_sheet = sheet_name if sheet_name.present? 
    return unless row_needs_processing?(row)
    row.delete_at(error_column_index) if error_column_index.present? #remove error data
    Hash.new.tap do |hash|
      if sheet_name.eql? "CompanyGroup"
        group_field_names.each do |name|
          Rails.logger.info "Logger 1 => process_row #{name}"
          header_name = actual_title(name)
          Rails.logger.info "Logger 2 => header_name #{header_name}"
          index = group_index_of(header_name)
          Rails.logger.info "Logger 2 => index #{index}"
          if index.nil?
            Rails.logger.error "Field #{name} with header '#{header_name}' not found! Skipping..."
            next # <== SKIP this field if index not found
          end

          Rails.logger.info ">> Field: #{name}, Title: #{header_name}, Index: #{index}, Row Value: #{row[index]}"

          hash[name] = row[index].to_s.sanitize! if row[index].present?

          translation_value = default_column_value(name)
          hash[name] = translation_value if translation_value.to_s.present?
        end
        group_field_names.each do |name|
          hash[name] =  modifier(name).call(self, hash[name], hash) if modifier(name) #key logic in modifiers
        end
        Rails.logger.info "Final hash: #{hash.inspect}"
      else
        field_names.each do |name|
          index = index_of(title(name))
          hash[name] = row[index].to_s.sanitize! if index.present?
          translation_value = default_column_value(name)
          hash[name] = translation_value if translation_value.to_s.present?
        end
        field_names.each do |name|
          hash[name] =  modifier(name).call(self, hash[name], hash) if modifier(name) #key logic in modifiers
        end
      end
      

      if dynamic_fields?
        dynamic_titles.each do |title|
          next if title.blank?
          index = index_of(title)
          name = field_name_for(title)
          hash[name] = row[index].to_s.sanitize! if index.present?
          title = self.field_name_for_description(title).presence || title if translation_header.try(:import_type) == "Reconciliation"
          translation_value = default_column_value(title)
          hash[name] = translation_value if translation_value.to_s.present?
        end
      end
      row_modifiers.each do |_modifier|
        _modifier.call(self, hash)
      end
    end
  end

  def row_needs_processing?(row)
    return false if row.blank? || row.detect(&:present?).blank? #ignore blank rows or rows with no values

    @file_uploader.increment_processed_rows
    return !already_processed?(row)
  end

  def already_processed?(row)
    false #TODO: some logic
  end

  def entity_change?(previous_row, current_row)
    return false if previous_row.blank?
    current_row.detect do |name, value|
      unique_header_field?(name) && previous_row[name] != value
    end.present?
  end

  def flush_entity(processed_rows, incoming_rows, live_run, sheet_name=nil)
    Rails.logger.info "flush_entity sheet_name #{sheet_name}----#{processed_rows}----#{custom_update_action}"
    return unless processed_rows.present?
    begin
      data_object = build_data_object(processed_rows)

      primary_hash = build_primary_hash(data_object[:header])
      primary_str = build_primary_str(primary_hash, data_object)

      validate_for_mandatory(data_object)
      if custom_update_action?
        # self.send(custom_update_action, primary_hash, data_object, live_run, sheet_name)
        if sheet_name.present?
          self.send(custom_update_action, primary_hash, data_object, live_run, sheet_name)
        else
          self.send(custom_update_action, primary_hash, data_object, live_run)
        end
      else
        entity_obj = populate_entity_object(primary_hash, data_object)
        entity_obj = validate_condition_for_create_request_uploader(entity_obj, service_provider) if @file_uploader.action == "Create Request" && service_provider.present?
	      #logger.info "inside flush_entity method #{entity_obj}"
        if (@file_uploader.action == "Create Pickup Request" && service_provider.nil?)
          entity_obj.consignor_name = Company.find(entity_obj.consignor_company_id).primary_user.try(:name)
          entity_obj.is_booked = true
        end
        live_run ? entity_obj.send(save_method) : (raise ShipxException.new(entity_obj.errors.full_messages.join("\n"), self) unless entity_obj.valid?)
      end
    rescue Exception => e
      @file_uploader.record_error(title_fields, e, incoming_rows, data_object, primary_str)
    ensure
      @file_uploader.record_process_complete(primary_str)
    end
  end

  def build_data_object(rows)
    data_object = { header: {}, lines: [] }

    rows.each_with_index do |row, index|
      data_object[:lines][index] = {}
      row.each do |name, value|
        add_to_header(data_object[:header], name, value) if header_field?(name)
        data_object[:lines][index][name] = format_value(name, value) if line_field?(name)
      end
    end
    data_object
  end

  def add_to_header(header_data, name, value)
    previous_value = header_data[name]
    if previous_value.nil?
      header_data[name] = format_value(name, value)
    elsif accumulate_header_field?(name)
      header_data[name] = add_to_value(name, previous_value, format_value(name, value))
    end
  end

  def add_to_value(name, previous_value, value)
    return previous_value if value.blank?
    return value if previous_value.blank?

    case column_type(name)
    when :integer, :float, :decimal then previous_value + value
    when :string
       value_already_added?(previous_value, value) ? previous_value : [previous_value, value].join(", ")
    else previous_value
    end
  end

  def value_already_added?(previous_value, value)
    previous_value.match(Regexp.new("(^|, )#{value}(,|$)")).present? ||
      previous_value.match(Regexp.new("(^|, )#{Regexp.escape(value)}(,|$)")).present?
  end

  def invoice_regex(value)
  end

  def build_primary_hash(header_data)
    header_data.select { |name, value| primary_field_names.include?(name) }
  end

  def validate_for_mandatory(data_object)
    has_error = validate_object(data_object[:header])
    data_object[:lines].each do |line_object|
      has_error ||= validate_object(line_object)
    end
    raise ShipxException.new("Missing values for mandatory field(s)", self) if has_error
  end

  def validate_object(object)
    object[:missing_value_fields] = []
    object.each do |name, value|
      object[:missing_value_fields] << "#{title(name)}" if mandatory_field?(name) && value_missing?(value, column_type(name))
    end
    object[:missing_value_fields].present?
  end

  def value_missing?(value, column_type)
    column_type == :boolean ? value.nil? : value.blank?
  end

  def format_value(name, value)
    value.sanitize! if value.kind_of?(String)
    case column_type(name)
    when :integer then TranstechHelper.int_value(value)
    when :float, :decimal then TranstechHelper.float_value(value)
    when :string,:text then sanitize_xlsx_str(value)
    when :date then Time.zone.parse(time_zonify(sanitize_xlsx_str(value.to_s))).try(:to_date)
    when :datetime then Time.zone.parse(time_zonify(sanitize_xlsx_str(value.to_s)))
    when :boolean then (['y','yes','true'].include?(value.to_s.downcase)) ? true : false
    else value
    end
  end

  def submodel_primary_data_for(submodel_name, line)
    primary_keys = submodel_primary_keys[submodel_name]
    return nil unless primary_keys.present?
    Hash.new.tap { |hash| primary_keys.each { |key| hash[key] = line[key] } }
  end

  def subobj_matches_primary_data?(subobj, primary_data)
    return nil unless primary_data.present?
    primary_data.detect { |k, v| subobj.send(column_name(k)) != v }.blank?
  end

  def populate_entity_object(primary_hash, data_object)
    entity_obj = get_entity_object(primary_hash) #gets the primary/main obj for this line. It also checks uniqueness for the primary keys

    data_object[:header].each do |name, value|
      method_to_call = column_name(name).to_s + "="
      if submodel(name).present?
        subobj = get_subobj_for_submodel_heirarchy(entity_obj, submodel(name))
        subobj.send(method_to_call, value) if subobj.present? && subobj.respond_to?(method_to_call)
      else
        entity_obj.send(method_to_call, value) if entity_obj.respond_to?(method_to_call)
      end
    end

    data_object[:lines].each_with_index do |line, index|
      line.each do |name, value|
        method_to_call = column_name(name).to_s + "="
        submodel_name = submodel(name)
        subobj_primary_data = submodel_primary_data_for(submodel_name, line) if submodel_name.present?
        if subobj_primary_data.present?
          subobj = subobj_for(entity_obj, submodel_name, nil, subobj_primary_data)
        else
          subobj = subobj_for(entity_obj, submodel_name, index + 1, nil)
        end
        subobj.send(method_to_call, value) if subobj.present? && subobj.respond_to?(method_to_call)
      end
    end

    entity_obj
  end

  def get_entity_object(primary_hash)
    obj = find_record_for(primary_hash)

    case db_action_type
    when :create
      raise ShipxException.new("Record already exists", self) if obj.present?
      model.new
    when :update
      raise ShipxException.new("Record not found", self) if obj.blank?
      obj
    when :create_or_update
      obj.presence || model.new
    else
      raise ShipxException.new("Bad configuration. DB action should be create, update or create_or_update", self)
    end
  end

  def find_record_for(primary_hash)
    return nil if primary_hash.blank?
    query = model.where(false)
    primary_hash.each { |name, value| query = query.where(column_name(name) => value) }
    obj = query.first
  end

  def get_subobj_for_submodel_heirarchy(obj, submodel_hierarchy)
    subobj = nil

    tempobj = obj
    submodel_hierarchy.split("/").each do |submodel|
      submodel, submodel_pos = submodel.split("|")
      submodel_pos = submodel_pos.blank? ? 1 : submodel_pos.to_i
      subobj = subobj_for(tempobj, submodel, submodel_pos, nil)
      tempobj = subobj
    end
    subobj
  end

  def subobj_for(obj, submodel, index, primary_data=nil) # for primary data or index
    return nil unless submodel.present? && obj.respond_to?(submodel)
    subobjs = obj.send(submodel)

    if subobjs.kind_of?(Array) || subobjs.kind_of?(ActiveRecord::Associations::CollectionProxy)# has_many relation
      subobj = nil
      subobjs = subobjs.to_a
      if primary_data.present? # subobj using primary data
        subobj = subobjs.detect { |_subobj| subobj_matches_primary_data?(_subobj, primary_data) }
        subobj = obj.send(submodel).build(primary_data) if subobj.blank?
      else # subobj using index
        subobjs.size.upto(index - 1) { |i| subobjs[i] = obj.send(submodel).build }
        subobj = subobjs[index - 1]
      end
      return subobj
    else # has_one, belongs_to
      return subobjs.presence || obj.send("build_#{submodel}")
    end
  end

  def build_primary_str(primary_hash, data_object=nil)
    arr = primary_hash.map { |key, value| "#{title(key)}=#{value}" }.presence || []

    if arr.blank? && data_object.present?
      data_object[:header].keys[0..2].map do |key|
        value = data_object[:header][key]
        arr << "#{title(key)}=#{value}" if value.present?
      end
    end
    arr.join("|")
  end

  def stamper_class
    ServiceProvider.stamper_class if ServiceProvider.respond_to?(:stamper_class)
  end

  def stamp_user(user)
    stamper_class.stamper = user if stamper_class.respond_to?(:stamper)
    Thread.current[:audited_user] = user
  end

  def unstamp_user
    stamper_class.stamper = nil if stamper_class.respond_to?(:stamper)
    Thread.current[:audited_user] = nil
  end

  def validate_condition_for_create_request_uploader(entity_obj,service_provider)
    #logger.info "############################### start validate method"
    #logger.info "############################### inside entity_obj #{entity_obj}"
    #logger.info "############################### inside service_provider #{service_provider}"

    entity_obj.destination_facility_id= Facility.find_by_company_id(entity_obj.consignee_company_id).id
    entity_obj.is_booked = true
    pickup, delivery = service_provider.serving_facilities(Facility.find(entity_obj.origin_facility_id), Facility.find(entity_obj.destination_facility_id), Coordinate.find_by_city(Facility.find(entity_obj.origin_facility_id).city), Coordinate.find_by_city(Facility.find(entity_obj.destination_facility_id).city),possible_facilities=nil, only_ship_from=false, only_ship_to=true,  deliver_from_pickup_for_same_state=false, User.find(entity_obj.creator_id), entity_obj.requester_id, Facility.find(entity_obj.origin_facility_id).try(:pin), Facility.find(entity_obj.destination_facility_id).try(:pin))
    #logger.info "############################### inside  requester_id #{entity_obj.requester_id}"

    entity_obj.quote_service_provider_responses.build(:serving_facility_id   => pickup,:delivery_facility_id  => delivery,:is_booked => true,:is_full_load_response => entity_obj.is_full_load,:number_of_trucks_suggested => entity_obj.number_of_trucks_required,:option_number => 1,:service_provider_id  => service_provider.id)
    #logger.info "############################### inside last entity_obj #{entity_obj}"
    #logger.info "######## print value of user : #{User.find(entity_obj.requester_id)}"
    return entity_obj
  end
end
