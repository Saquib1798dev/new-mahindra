class Integration::ChallansController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  before_filter :get_service_provider
  before_filter :get_shipper

  CREATE_ROOT_NODE_NAME = :challan
  EVENT_ATTRIBUTES = [:event_type, :description, :event_location_display_name, :occurred_at, :recorded_at, :lat, :lng]
  CHARGE_LINE_ITEM_METHODS = [:description, :total_charge, :unit_charge, :units, :unit_measure, :estimated_units]
  PAYMENT_METHODS  = [:payment_date, :payment_type, :amount, :payment_mode, :ref1, :ref1_name, :ref2, :ref2_name]

  def show
    @challan = @shipper.challans_or_outgoing_lrs.find_by_id(params[:id]) if params[:id].present?
    @challan = @shipper.challans_or_outgoing_lrs.find_by_number(params[:number]) if @challan.blank? && params[:number].present?
    if @challan.blank?
      raise ActiveRecord::RecordNotFound, "Challan not found."
    else
      respond_to do |format|
        challan_xml = @challan.to_xml
        format.xml  { render :xml => challan_xml }
        format.json  { render :json => Hash.from_xml(challan_xml).to_json }
      end
    end
  end

  def list
    # Responds error if number of requested numbers are more than 25
    if params[:challan].present? && params[:challan][:number].kind_of?(Array) && params[:challan][:number].uniq.size > 25
      raise APIError.new(message: "Too many Numbers requested. Please request for less or equal to 25 Numbers", status: APIError::RecordInvalid, code: "API00052")
    end 

    if params[:challan].blank? || !params[:challan].to_h.is_a?(Hash) || params[:challan].reject{|k, v| v.blank? || k.to_s == "shipper_id"}.blank?
      raise APIError.new(message: "Invalid input", status: APIError::RecordInvalid, code: "API00015")
    end

    chs = get_challans_list(params)

    if chs.present?
      parent_attributes, children = get_template
      xml_data = chs.to_xml(only: {}, methods: parent_attributes, include: children, procs: get_proc, root: 'challans')
      respond_to do |format|
        format.xml  { render xml: xml_data}
        format.json { render json: Hash.from_xml(xml_data).to_json }
      end
    else
      respond_to do |format|
        format.xml  { render xml: {}.to_xml(root: 'challans') }
        format.json { render json: {challans: []}.as_json }
      end
    end
  end

  private 

  def get_service_provider
    service_provider_id = params[:challan].try(:[], :service_provider_id).presence
    service_provider_id = service_provider_id.to_i if service_provider_id.present?
    service_provider_company_code = params[:challan].try(:[], :service_provider_company_code).presence || ""
    if service_provider_id.present? || service_provider_company_code.present?
      @service_provider = current_company if current_company.is_a?(ServiceProvider) && !current_company.shipx_customer? && ((current_company_id == service_provider_id.to_i) || (current_company&.code&.present? && current_company&.code&.downcase == service_provider_company_code&.downcase))
      @service_provider = current_company.vendor_companies_for(service_provider_id, service_provider_company_code, "").try(:last) if @service_provider.blank?
    elsif current_company.is_a?(ServiceProvider) && !current_company.shipx_customer?
      @service_provider = current_company
    end
  end

  def get_shipper
    shipper_id = params[:challan].try(:[], :shipper_id).presence
    shipper_id = shipper_id.to_i if shipper_id.present?
    shipper_company_code = params[:challan].try(:[], :shipper_company_code).presence || ""
    if shipper_id.present? || shipper_company_code.present?
      @shipper = current_company if current_company.is_a?(ServiceProvider) && current_company.shipx_customer? && ((current_company_id == shipper_id.to_i) || (current_company&.code&.present? && current_company&.code&.downcase == shipper_company_code&.downcase))
      @shipper = current_company.customer_companies_for(shipper_id, shipper_company_code, "").select{|c| c.shipx_customer? } if @shipper.blank?
    elsif current_company.is_a?(ServiceProvider)
      @shipper = current_company.shipx_customer? ? current_company : current_company.primary_customers.select{|c| c.shipx_customer? }
    end
    if @shipper.is_a?(Array)
      raise APIError.new(message: "Unable to find shipper", status: APIError::RecordInvalid, code: "API00015") if @shipper.size > 1
      @shipper = @shipper.first
    end
  end

  # def add_original_shipper_criteria(params)
  #   return unless params[:lr].present? || current_company.blank?

  #   shipper_id = params[:lr]['shipper-id'].presence || params[:lr][:shipper_id].presence
  #   shipper_id = shipper_id.to_i if shipper_id.present?
  #   shipper_company_code = params[:lr]['shipper-company-code'].presence || params[:lr][:shipper_company_code].presence
  #   shipper_group        = params[:lr]['shipper-company-group'].presence || params[:lr][:shipper_company_group].presence
  #   return if shipper_id.blank? && shipper_company_code.blank? && shipper_group.blank?


  #   if current_company.is_a?(Shipper) &&
  #       ((shipper_id.present? && current_company_id == shipper_id) || 
  #        (shipper_company_code.present? && current_company.code.to_s.downcase == shipper_company_code.downcase))
  #     params[:lr][:shipper_id] = current_company.id
  #   end

  #   shipx_customer = current_company.shipx_customer
  #   company = (current_company.shipx_customer? || shipx_customer.primary_customer?(current_company)) ? current_company : shipx_customer

  #   if params[:lr][:shipper_id].blank? && (shipper_company_code.present? || shipper_id.present?)
  #     shipper = company.customer_companies_for(shipper_id, shipper_company_code, "")
  #     raise APIError.new(message: "Unable to find Shipper", status: APIError::RecordInvalid, code: "API00015") unless shipper.present?
  #     params[:lr][:shipper_id] = shipper.first.try(:id)
  #   end

  #   if params[:lr][:shipper_id].blank? && shipper_group.present?
  #     group_ids = CompanyGroup.where(name: shipper_group, holder_id: company.id, company_type: 'customer').pluck(:id).compact.uniq if shipper_group.present?
  #     shipper_ids = company.primary_customers.where(company_group_id: group_ids).pluck(:id).compact.uniq if group_ids.present?
  #     raise APIError.new(message: "Unable to find Shipper", status: APIError::RecordInvalid, code: "API00015") unless shipper_ids.present?
  #     params[:lr][:shipper_id] = shipper_ids
  #   end
  # end

  def get_template(options={})
    parent_attributes =  [:number, :id, :readable_status, :is_full_load, :request_id, :provided_service_name, :service_provider_id, :service_provider_code, :vehicle_number]
    parent_attributes += [:original_shipper_name, :original_shipper_code, :shipper_name, :shipper_code]
    parent_attributes += [:consignor_city, :consignor_state, :consignor_pin, :consignor_phone]
    parent_attributes += [:consignee_city, :consignee_state, :consignee_pin, :consignee_phone]
    parent_attributes += [:payment_mode, :cod_amount, :weight, :weight_measure, :volume, :volume_measure, :chargable_weight, :number_of_pieces]
    parent_attributes += [:delivered_at, :last_event_at, :invoice_number]
    parent_attributes += [:dispatch_date, :original_eta, :ready_for_pickup_at, :current_eta, :created_at]
    parent_attributes += [:truck_category_name, :requestable_number]

    children = Hash.new.tap do |h|
                 if options.present? 
                   h[:charge_line_items] = { only: {}, methods: CHARGE_LINE_ITEM_METHODS } if options[:charge].present?
                   h[:payments] = { only: {}, methods: PAYMENT_METHODS } if options[:payments].present?
                   h[:attachments] = { only: {}, methods: [:document_file_name, :document_type] } if options[:attachments].present?
                 end
               end

    return [parent_attributes, children]
  end

  def get_challans_list(params)
    return [] if params.blank? || @shipper.blank?
    identifier = params[:challan].present? && params[:challan][:number].presence || nil

    if identifier.present?
      identifier = [identifier].flatten.compact.map(&:to_s)
      chs = ["yes", "y"].include?(params[:challan][:include_canceled_challans]&.downcase) ? @shipper.challans_or_outgoing_lrs.where(number: identifier).compact : @shipper.challans_or_outgoing_lrs.where(number: identifier).uncanceled.compact
      chs = chs.select{ |ch| ch.present? && [lr.shipper_id, lr.service_provider_id].compact.include?(current_company_id)}.compact
      chs = chs.select{ |ch| ch.consignor_city&.to_s&.downcase == params[:challan][:consignor_city]&.to_s&.downcase } if params[:challan][:consignor_city].present?
      chs = chs.select{ |ch| ch.consignor_state&.to_s&.downcase == params[:challan][:consignor_state]&.to_s&.downcase } if params[:challan][:consignor_state].present?
      chs = chs.select{ |ch| ch.consignee_city&.to_s&.downcase == params[:challan][:consignee_city]&.to_s&.downcase } if params[:challan][:consignee_city].present?
      chs = chs.select{ |ch| ch.consignee_state&.to_s&.downcase == params[:challan][:consignee_state]&.to_s&.downcase } if params[:challan][:consignee_state].present?
      chs.compact
    else
      query = ["yes", "y"].include?(params[:challan][:include_canceled_lrs]&.downcase) ? @shipper.challans_or_outgoing_lrs : @shipper.challans_or_outgoing_lrs.uncanceled
      query = query.where("transport_orders.service_provider_id = ?", @service_provider.id) if @service_provider.present?
      query = query.where('transport_orders.id > ?', params[:last_id].to_i) if params[:last_id].present?
      query = add_criteria_filter(TransportOrder, params[:challan], query) if params[:challan].present?
      query = get_inner_criteria_for(query, params[:challan]) if params[:challan].present?
      query = query.order('transport_orders.id ASC')
      ch_includes = [:provided_service, :consignor_address, :consignee_address, :vehicle, :truck_category, :service_provider, :quote]
      ch_includes += [:events] if can_show_events

      if params[:page].present? && params[:page].to_i > 0
        query = query.includes(ch_includes)
        chs = query.paginate(page: params[:page].to_i, per_page: INTEGRATION_MAX_RECORDS).all
      else
        ch_ids = query.pluck('transport_orders.id').first(100)
        chs = TransportOrder.where(id: ch_ids).order('id ASC').includes(ch_includes).all
      end
      chs
    end
  end

  def get_inner_criteria_for(query, params)
    if params[:vehicle_number].present?
      vehicle_id = Vehicle.where(registration_number: TranstechHelper.sanitize_str(params[:vehicle_number]).try(:upcase)).joins(:subscribed_vehicles).where("subscribed_vehicles.company_id = ?", (@service_provider.presence || @shipper).id).pluck('vehicles.id')
      if vehicle_id.present?
        query = query.where(vehicle_id: vehicle_id)
      else
        raise APIError.new(message: "Invalid Vehicle number", status: APIError::RecordInvalid, code: "API00015")
      end
    end

    if params[:truck_category_name].present?
      truck_category_id = (@service_provider.present? && @service_provider.serviced_truck_categories.present? ? @service_provider : @shipper).serviced_truck_categories_by_name(params[:truck_category_name]).try(:truck_category_id)
      if truck_category_id.present?
        query = query.where(truck_category_id: truck_category_id)
      else
        raise APIError.new(message: "Invalid Truck Category name", status: APIError::RecordInvalid, code: "API00015")
      end
    end

    challan_ids = []
    if params[:trip_number].present?
      challan_ids += Manifest.where(number: params[:trip_number]).map{|m| m.challan.try(:id) }
      raise APIError.new(message: "Invalid Trip number", status: APIError::RecordInvalid, code: "API00015") if challan_ids.compact.blank?
    elsif params[:lr_number].present?
      challan_ids += Lr.where(number: params[:lr_number]).map{|lr| lr.challan.try(:id) }
      raise APIError.new(message: "Invalid Lr number", status: APIError::RecordInvalid, code: "API00015") if challan_ids.compact.blank?
    end
    query = query.where(id: challan_ids.compact) if challan_ids.compact.present?
    
    lane_operation_types = []
    lane_operation_types += ["is_pickup_lane"] if ["yes", "y"].include?(params[:only_pickup_lane].to_s.downcase)
    lane_operation_types += ["is_line_haul_lane"] if ["yes", "y"].include?(params[:only_line_haul_lane].to_s.downcase)
    lane_operation_types += ["is_delivery_lane"] if ["yes", "y"].include?(params[:only_delivery_lane].to_s.downcase)
    lane_operation_types_str = lane_operation_types.map { |state| "cp.#{state} = '1'" }.join(' OR ')
    query = query.where("(request_id in (select req.id from requests req where requestable_id in (select m.id from manifests m where m.lane_id in (select cp.id from coordinate_pairs cp where #{lane_operation_types_str}))))") if lane_operation_types_str.present?
    query
  end

  def get_proc
    Proc.new do |op, rec|

      op[:builder].tag!('original_eta', rec.publish_original_eta)
      op[:builder].tag!('current_eta', rec.publish_current_eta)
      op[:builder].tag!('display_delivery_date', TranstechHelper.notify_date(rec&.delivered_at)) if rec.delivered_at.present?
      op[:builder].tag!('tracking-hash-url',rec.tracking_hash_url)
      if can_show_lrs.present?
        _lrs = rec.requestable_for_billing.is_a?(Manifest) ? rec.requestable_for_billing.lrs : rec.requestable.is_a?(Lr) ? [rec.requestable] : []
        lr_attributes =  [:number, :id, :readable_status, :is_full_load, :provided_service_name, :service_provider_id, :ref1, :ref2, :service_code, :delivery_vehicle_number, :tracking_hash]
        lr_attributes += [:original_shipper_name, :original_shipper_code, :shipper_name, :shipper_code]
        lr_attributes += [:consignor_company_id, :consignor_company_name, :consignor_facility_name, :consignor_facility_code, :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone]
        lr_attributes += [:consignee_company_id, :consignee_company_name, :consignee_facility_name, :consignee_facility_code, :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone]
        lr_attributes += [:payment_mode, :weight, :weight_measure, :volume, :volume_measure, :chargable_weight, :number_of_items]
        lr_attributes += [:delivered_at, :delivered_at_location, :delivered_to_contact_name, :last_event_at, :invoice_number]
        lr_attributes += [:dispatch_date, :original_eta, :ready_for_pickup_at, :tracking_status, :current_eta, :created_at]
        lr_attributes += [:pickup_branch_code, :delivery_branch_code, :truck_category_name]
        lr_attributes += [:cod_amount, :tracking_hash_url]
        get_product_proc = Proc.new do |op,rec|
          rec.display_lr_contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:product_name, :product_description, :inventory_reference_number, :units, :unit_type], root: 'products')
        end
        _lrs.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs: get_product_proc, methods: lr_attributes, root: 'lrs')
      end
      user = current_user.try(:subscribed_event_types).present? ? current_user : nil
      (can_show_events ? rec.all_events(user) : []).to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: EVENT_ATTRIBUTES, root: 'events')
    end
  end

  def can_show_events
    return false if params.present? && params[:challan].present? && params[:challan][:skip_events].present? && ["y", "yes"].include?(params[:challan][:skip_events].to_s.downcase)
    true
  end

  def can_show_lrs
    return true if params.present? && params[:challan].present? && params[:challan][:show_lrs].present? && ["y", "yes"].include?(params[:challan][:show_lrs].to_s.downcase)
    false
  end
end