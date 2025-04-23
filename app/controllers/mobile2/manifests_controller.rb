class Mobile2::ManifestsController < Mobile2::Mobile2Controller
  layout 'mobile2'
  before_action :service_provider_login_required
  before_action :get_service_provider
  before_action :only => [:create_trip] {|c| c.authorize_filter(:can_create_trip) }
  before_action :get_lr_or_manifest, only: [:eventable_entry_form, :record_event_form]
  before_action :only => [:eventable_entry_form, :record_event_form] {|c| c.authorize_filter([:record_event_lr_on_mobile, :record_event_manifest_on_mobile]) }
  before_action :get_manifest , only: [:show, :assign_vehicle_driver, :update_vehicle_truck_category,
                                       :create_challan_procurement,:update_event, :place_vehicle,:trip_details, :lr, :dispatch_trip_form,
                                       :dispatch_trip, :attachments, :get_vehicle_number_scan, :create_lr, :lr_details, :lrs_list,
                                       :consignor_lrs_count_list, :get_lr_number_scan, :update_close_form, :update_close, :vehicle_arrived_event_form,
                                       :create_vehicle_arrived_event, :add_lr_dispatch_trip, :add_lr_dispatch_trip_execute, :first_step_errors,
                                       :get_seal_number_by_scan, :get_seal_number2_by_scan]
  before_action :only => [:dispatch_trip, :dispatch_trip_form, :create_lr, :trip_details, :lr_details, :lr, :place_vehicle,
                          :add_lr_dispatch_trip, :add_lr_dispatch_trip_execute]  {|c| c.authorize_filter([:manage_trip_on_handheld])}
  before_action :only => [:create_trip]  {|c| c.authorize_filter([:create_trip_on_handheld])}
  before_action :only => [:driver_is_exist, :get_vehicle_number]  {|c| c.authorize_filter(nil, skip_check=true)} #Log the entry & skip_check

  def index
    if params[:delivery_srch_term].present? || params[:name] == 'deliveries' || params[:delivery_srch_term]== ""
      @manifests =  current_user.all_active_dispatched_manifests.where("manifests.manifest_date <= ?", Time.current.tomorrow.end_of_day)
    else
      @manifests = current_user.all_active_before_dispatch_manifests.where("manifests.manifest_date <= ?", Time.current.tomorrow.end_of_day)
    end
    search_term = params[:delivery_srch_term].presence || params[:srch_term]
    @manifests = search_term.present? ? filter_manifests(@manifests, search_term) : @manifests.limit(30).all
  end

  def show
    if @manifest.present?
      init_manifest_for_input("show")
    else
      flash[:error] = "Please choose a valid manifest"
      redirect_to mobile_trips_path
    end
  end

  def create_trip
    @manifest = @service_provider.manifests.new(params[:manifest])
    @manifest.service_option_id = ProvidedServiceOption.find_by_id(params[:ftl_service_option_id]).try(:service_option_id) if params[:manifest].present?
    if @manifest.is_trip_city_state_valid? && @manifest.save
      create_procurement_request if @manifest.truck_category_id.present?
      redirect_to assign_vehicle_driver_mobile2_manifest_path(@manifest.id)
    else
      error = []
      error << 'City State should be selected from autosuggestion' unless @manifest.is_trip_city_state_valid?
      error << 'No subscribed service/ Vehicle request  Only is not enabled for lane' if @manifest.lane.present? && !@manifest.lane&.vehicle_request_only? && @manifest.lane&.lane_services.blank?
      flash[:error] = error.join(", ") if error.present?
      render :action => 'create_trip'
    end
  end

  def assign_vehicle_driver
    @manifest 
    @lane_list = current_company.valid_vendor_list_for(@manifest.procurement_request, nil, true)
  end

  def get_vehicle_number
    driver = current_user.try(:drivers).try(:last)
    vehicle_number = params[:id].presence || params[:manifest].present? && params[:vehicle_number]
    if vehicle_number.present?
      vehicle = Vehicle.find_by_registration_number(Vehicle.sanitize(vehicle_number))
      if vehicle.present? && vehicle.try(:attached_vehicles).present?
         manifest = Manifest.find_by_id params[:manifest]
        _at_vehilce = vehicle.attached_vehicles.where(service_receiver_id: current_company_id)
         at_vehicle = _at_vehilce.select { |v| manifest.manifest_date >= v.starts_at && manifest.manifest_date <= v.ends_at }.last
         at_vehicle = _at_vehilce.select { |v|  Time.now  >= v.starts_at &&  Time.now  <= v.ends_at }.last unless at_vehicle.present?
        if at_vehicle.present?
          driver = at_vehicle.driver.presence || driver
          render json: { service_provider: at_vehicle.service_provider, vehicle: at_vehicle.vehicle.truck_category, driver: driver}
        else
          render json:  {vehicle: vehicle.truck_category, driver: driver}
        end
      else
        if vehicle.present? && vehicle.vehicle_availability.present?
          av_vehicle = vehicle.vehicle_availability
          driver = av_vehicle.driver.presence || driver
          render json:  {service_provider: av_vehicle.service_provider, vehicle: av_vehicle.truck_category, driver: driver}
        elsif vehicle.present? && vehicle.try(:truck_category).present?
          render json:  { vehicle: vehicle.truck_category, driver: driver}
        else
          render json: false
        end 
      end
    else
      render json:  false
    end
  end

  def get_vehicle_number_scan
    @lane_list = current_company.valid_vendor_list_for(@manifest.procurement_request, nil, true)
    render 'assign_vehicle_driver', vehicle_number: params[:vehicle_number]
  end

  def create_challan_procurement
  form_challan_params
  if !params[:challan][:driver1_id].nil?
    begin
      find_or_create_vehicle(params[:vehicle_number])
      @manifest.update_attributes!(params[:manifest])
      create_procurement_response
    rescue Exception => e
      flash[:warning] = e.message
    end
    @lane_list = current_company.valid_vendor_list_for(@manifest.procurement_request, nil, true)
    if Manifest.find(@manifest.id).challan.present?
      redirect_to mobile2_manifests_path
    else
      render 'assign_vehicle_driver'
    end
  else
    flash[:error] = "Please choose a valid Mobile Number"
    redirect_to assign_vehicle_driver_mobile2_manifest_path(id: @manifest, vehicle_number: params[:vehicle_number])
  end
  end

  def update_vehicle_truck_category 
    @manifest.update_attributes(params[:manifest])
    get_or_build_procurement
    @lane_list = current_company.valid_vendor_list_for(@manifest.procurement_request, nil, true)
    if @manifest 
      render json:  @lane_list
    else
      render json:  false
    end
  end

  def trip_details
  end

  def eventable_entry_form
  end

  def record_event_form
    if params[:number].blank?
      flash[:error] = "#{params[:toggler].camelize} field can't be blank!"
      render "eventable_entry_form"
    elsif @event_for.nil? && params[:number].present?
      flash[:error] = "Please enter Valid #{params[:toggler].camelize} Number!"
      render "eventable_entry_form"
    else
      @event = build_new_event(@event_for)
    end
  end

  def lr
    if @manifest.present? && @manifest.allow_lr_creation?
      @consignment = @manifest.build_consignment_for_static_route
      add_lines_to_consignment(@consignment, @manifest)
    else
      flash[:error] = "Please choose a valid manifest"
      redirect_to_referer_or_default(manifests_path)
    end
  end

  def create_lr
    params_lr_contents = params[:lr][:lr_contents_attributes]
    params[:lr][:belongs_to_generic_trip] = @manifest.is_generic_trip?
    form_lr_params
    count = params[:lr][:lr_contents_attributes].reject {|k,v| v['units'] == ""}.values.reject{|k| k['weight_input'] != ""}.count
    if @manifest.present? && @manifest.allow_lr_creation?
      begin
        [:service_provider_id, :consignor_address_name, :consignee_address_name].each do |k|
          params[:lr].delete(k)
        end
        if @manifest.can_create_outsourced_lr_with_secondary?
          params[:lr][:shipper_id] = ""
          _company = @manifest.get_primary_service_provider_for_outsourced_lr_creation.presence || @manifest.lane.company_group_holder
        else
          _company = current_company
        end

        raise "Error in creating lr" unless _company.present?

        @consignment = _company&.lrs.build(params[:lr])
        @consignment.consignment_value = @consignment.consignment_invoice.map{|c| c.invoice_value}.compact.reduce(:+).to_f
        @consignment.create_or_update_transport_order_extension!(params["toe"])
        if @consignment.is_org_dest_city_state_validate?(params) && (count == 0 || params[:lr][:weight].present? && params[:lr][:weight] != '0')
          if count > 0
            total = count * (params[:lr][:weight]).to_i
            params[:lr][:weight] = params[:lr][:weight].to_i + total
          end
          params[:lr][:weight] = params[:lr][:lr_contents_attributes].values.count {|v| v['unit_weight']}
          Lr.transaction do
            @manifest.lock!
            if @manifest.can_create_outsourced_lr_with_secondary?
              @consignment.create_with_secondary!
              @sec_lr = @consignment.secondary_transport_order
              raise "Error in creating Primary and Secondary lrs" unless @sec_lr.present?
            else
              raise "Could not create LR: #{@consignment.errors.full_messages.join(',')}" unless @consignment.set_and_save
              @sec_lr = @consignment
            end
            if params[:lr][:loading_finished_at].present?
              pickup = params[:lr][:loading_finished_at].presence && Time.zone.parse(params[:lr][:loading_finished_at])
              @sec_lr.record_pickup_and_save(current_user, {loading_finished_at: pickup, pickedup_through: params[:lr][:pickedup_through].presence || 'Mobile2App'})
            end
            @manifest.add_lrs!([@sec_lr.id], @sec_lr.consignor_address_id)
            if @manifest.dispatched? && params[:dispatch_flag] == "true" && params[:lr_dispatch_date].present?
              @sec_lr.create_and_add_to_manifest!(@manifest, params[:lr_dispatch_date])
            end
          end
          redirect_to lr_details_mobile2_manifest_path(@manifest, lr: @sec_lr)
        else
          if !@consignment.is_org_dest_city_state_validate?(params)
            raise "Please select City State from Auto-suggestion"
          else
            raise "Please enter a weight"
          end
        end
      rescue Exception => e
        flash[:warning] = e.message
        @consignment = @manifest.build_consignment_for_static_route if @consignment.blank?
        @consignment.lr_contents.delete_all
        params_lr_contents.to_h.map{|k,v| @consignment.lr_contents.new(v) if v["product_id"].present?}
        params["consignment_type"]= params["toe"]["consignment_type"]
        render :action => 'lr'
      end
    else
      flash[:warning] = "Please choose a valid manifest"
      redirect_to manifests_path
    end
  end

  def lr_details
    @lr = ::Lr.find(params[:lr])
    @eway_bill_details = ConsignmentInvoice.where(lr_id: @lr.id).
                          select{|c_i| c_i if c_i.eway_bill_number.present?}.
                          map{|ci| [ci.eway_bill_number.presence || '',formatted_date2(ci.eway_bill_expiry_date) || '',ci.eway_status_humanized || '']}
  end

  def consignor_lrs_count_list
    group_by_attrs = [:consignor_company_name, :consignor_company_id, :consignor_address_name, :consignor_address_id, :consignor_city, :consignor_state]
    attempted_lr_ids = @manifest.active_manifest_lrs.where(status: ManifestLr::STATUS_ATTEMPTED).map(&:lr_id)
    @lrs_list = @manifest.lrs.preload(:consignor_company, :consignor_address, :manifest_lrs).sort_by(&:consignor_company_id).group_by{|lr| group_by_attrs.map{|atr| lr.try(atr)}}
    @lrs_list = @lrs_list.map{|k,v| {Hash[group_by_attrs.zip(k)] => [v.count(&:pickup_recorded?), v.select(&:created?).partition{|lr| attempted_lr_ids.include?(lr.id)}.map(&:size)].flatten}}.map{|k,v| k.first}
  end

  def lrs_list
    @lrs = @manifest.lrs
    if params[:picked].present?
      attrs = params.select{|k| [:consignor_company_name, :consignor_company_id, :consignor_address_id, :consignor_city, :consignor_state].include?(k.to_sym)}
      query_str = "manifest_lrs.status #{'not' unless params[:attempted].present?} in (?)"
      @lrs = @lrs.where(query_str, [ManifestLr::STATUS_ATTEMPTED]).where(state: params[:picked] == 'true' ? Lr::PICKUP_RECORDED : Lr::CREATED).where(attrs)
      redirect_to(consignor_lrs_count_list_mobile2_manifest_path(@manifest)) if @lrs.blank?
    end 
  end

  def add_edit_driver
    begin
    driver1 = find_or_create_driver(params[:driver1_name], params[:driver1_license], params[:driver1_mobile_number],params[:driver1_country_code]) if params[:driver1_mobile_number].present?
    driver2 = find_or_create_driver(params[:driver2_name], params[:driver2_license], params[:driver2_mobile_number],params[:driver2_country_code]) if params[:driver2_mobile_number].present?
    render json: true
    rescue Exception => e
      render json:  {:error => e.message}
    end
  end

  def driver_is_exist
    drivers = Driver.where("company_id is null")
    driver_facility_ids = Driver.driver_facility_ids(params[:requestable_type], params[:requestable_id], current_user).presence || []
    if driver_facility_ids.compact.present?
      driver_facility_ids = driver_facility_ids.compact.uniq
      drivers = drivers.where('not exists (select 1 from subscribed_drivers where driver_id = drivers.id and company_id = ?) OR exists (select 1 from subscribed_drivers where driver_id = drivers.id and company_id = ? and (facility_id is NULL or facility_id in (?)))', current_company.id, current_company.id, driver_facility_ids)
    end
    d = drivers.where("mobile_number like ?", "%#{params[:driver2_mobile_number]}").last if params[:driver2_mobile_number].present? && params[:driver2_mobile_number].length > 5
    d = drivers.where("mobile_number like ?", "%#{params[:driver1_mobile_number]}").last if params[:driver1_mobile_number].present? && params[:driver1_mobile_number].length > 5
    
    country_code = TranstechHelper.get_country_code(d.try(:mobile_number)) if d.present?
    if d
      render json: { driver: d ,country_code: country_code}
    else
      render nothing: true
    end
  end

  def place_vehicle
    @document = @manifest.challan
    @event = build_new_event(@document)
    @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@document.class.name, Event::VEHICLE_PLACED).try(:id)
  end

  def update_event
    event  = @manifest.challan.events.build
    if event.update_attributes(params[:event])
      flash[:notice] = "Successfully recorded event update."
      redirect_to trip_details_mobile2_manifest_path(@manifest)
    end
  end

  def dispatch_trip_form
    if @manifest.can_show_dock_out_checklist?(current_user)
      @check_lists  = current_user.get_checklists_for("Vehicle dispatch",current_user).first
      @list_details = CheckListHeader.find(@check_lists.try(:id)).check_list_header_details.where(status:'Active') if @check_lists.present?
    end
  end

  def dispatch_trip
    event_location_facility_id, event_location, location_type = @manifest.default_event_location(current_user)
    event_hash = {event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(@manifest.class.name, Event::DISPATCHED).try(:id),
                  event_location_facility_id: event_location_facility_id, event_location: event_location,
                  occurred_at: params.try(:[], :challan).try(:[], :dispatch_date), reported_by: current_user.try(:name), location_type: location_type, description: 'Mobile dispatch'}
    event_hash[:seal_number] = params.try(:[], :challan).try(:[], :seal_number).presence || @challan.try(:seal_number).to_s.split(',').first
    if params.try(:[], :challan).try(:[], :seal_number2).present?
      event_hash[:seal_number2] = params.try(:[], :challan).try(:[], :seal_number2).presence || @challan.try(:seal_number).to_s.split(',').last
      params[:challan][:seal_number] += ','+params[:challan][:seal_number2]
      params[:challan].delete(:seal_number2)
    end
    begin
      if @manifest.closed?
        flash[:warning] = "Trip already closed"
        redirect_to mobile2_manifests_path
      else
        @manifest.dispatch(event_hash)
        event = @manifest.events.where(event_type: Event::DOCK_OUT).where(event_location_facility_id: event_location_facility_id).last
        params[:response_type_id] = event.try(:id)
        CheckListResponseHeader.create_or_check_list_response(params.to_h)
        # flash[:notice] = "Successfully recorded dispatch"
        @manifest.challan.update_attributes(params.try(:[], :challan)) if @manifest.try(:challan).present?
        redirect_to mobile2_manifests_path
      end
    rescue Exception => e
      @event = @manifest.events.new(event_hash)
      @event.errors.add(:base, e.message)
      @check_lists  = current_user.get_checklists_for("Vehicle dispatch",current_user).first
      @list_details = CheckListHeader.find(@check_lists.try(:id)).check_list_header_details.where(status:'Active') if @check_lists.present?
      flash[:warning] = e.message
      render :action => 'dispatch_trip_form'
    end
  end

  def get_seal_number_by_scan
    @check_lists  = current_user.get_checklists_for("Vehicle dispatch",current_user).first
    @list_details = CheckListHeader.find(@check_lists.try(:id)).check_list_header_details.where(status:'Active') if @check_lists.present?
    render :action => 'dispatch_trip_form', seal_number: params[:seal_number], seal_number2: params[:seal_number2]
  end

  def get_seal_number2_by_scan
    @check_lists  = current_user.get_checklists_for("Vehicle dispatch",current_user).first
    @list_details = CheckListHeader.find(@check_lists.try(:id)).check_list_header_details.where(status:'Active') if @check_lists.present?
    render :action => 'dispatch_trip_form', seal_number2: params[:seal_number], seal_number: params[:seal_number]
  end

  def add_lr_dispatch_trip
    @consignment = @manifest.build_consignment_for_static_route
    add_lines_to_consignment(@consignment, @manifest)
  end

  def add_lr_dispatch_trip_execute
    event_location_facility_id, event_location, location_type = @manifest.default_event_location(current_user)
    event_hash = {event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(@manifest.class.name, Event::DISPATCHED).try(:id),
                  event_location_facility_id: event_location_facility_id, event_location: event_location,
                  occurred_at: params.try(:[], :lr).try(:[], :dispatch_date), reported_by: current_user.try(:name), location_type: location_type, description: 'Mobile dispatch'}
    event_hash[:seal_number] = params.try(:[], :lr).try(:[], :seal_number).presence || @manifest.try(:challan).try(:seal_number).to_s.split(',').first 
    if @manifest.seal_number_count > 1
      event_hash[:seal_number2] = params.try(:[], :lr).try(:[], :seal_number2).presence || @challan.try(:seal_number).to_s.split(',').last 
      params[:lr][:seal_number] += ','+params[:lr][:seal_number2].to_s if params[:lr][:seal_number2].present?
    end
    params[:lr][:belongs_to_generic_trip] = @manifest.is_generic_trip?
    begin
      raise "Consignor cannot be blank." if !@manifest.is_generic_trip? && params.try(:[], :lr).try(:[], :consignor_address_id).blank?
      raise "Consignee cannot be blank." if !@manifest.is_generic_trip? && params.try(:[], :lr).try(:[], :consignee_address_id).blank?
      raise "Seal Number cannot be blank." if @manifest.seal_number_required? && event_hash[:seal_number].blank? && @manifest.seal_number_count > 0
      raise "Seal2 Number cannot be blank." if @manifest.seal_number_required? && event_hash[:seal_number2].blank? && @manifest.seal_number_count > 1
      raise "Seal Number should be within 20 characters." if @manifest.seal_number_required? && @manifest.seal_number_count > 0 && (event_hash[:seal_number].try(:size) != nil && event_hash[:seal_number].try(:size) > 20)
      raise "Seal2 Number should be within 20 characters." if @manifest.seal_number_required? && @manifest.seal_number_count > 1 && (event_hash[:seal_number2].try(:size) != nil && event_hash[:seal_number2].try(:size) > 20)

      params_lr_contents = params[:lr][:lr_contents_attributes]
      form_lr_params
      count = params[:lr][:lr_contents_attributes].reject {|k,v| v['units'] == ""}.values.reject{|k| k['weight_input'] != ""}.count

      [:service_provider_id, :consignor_address_name, :consignee_address_name, :seal_number2].each do |k|
        params[:lr].delete(k)
      end
      @consignment = current_company.lrs.build(params[:lr])
      @consignment.create_or_update_transport_order_extension!(params["toe"])
      if !@consignment.is_org_dest_city_state_validate?(params)
        raise "Invalid City State"
      elsif count == 0 || params[:lr][:weight].present? && params[:lr][:weight] != '0'
        if count > 0
          total = count * (params[:lr][:weight]).to_i
          params[:lr][:weight] = params[:lr][:weight].to_i + total
        end
        params[:lr][:weight] = params[:lr][:lr_contents_attributes].values.count {|v| v['unit_weight']}
        Manifest.transaction do
          @manifest.lock!
          raise "Could not create LR: #{@consignment.errors.full_messages.join(',')}" unless @consignment.set_and_save
          raise "Could not add Lr  to trip" unless @manifest.add_lrs([@consignment.id], @consignment.consignor_address_id)
          @manifest.dispatch(event_hash)
        end
        redirect_to mobile2_manifests_path
      else
        raise "empty weight!"
      end
    rescue Exception => e
      @event = @manifest.events.new(event_hash)
      @event.errors.add(:base, e.message)
      flash[:warning] = e.message
      @consignment.lr_contents.delete_all if @consignment.try(:lr_contents).present?
      @consignment = @manifest.build_consignment_for_static_route unless @consignment.present?
      add_lines_to_consignment(@consignment, @manifest)
      @consignment.attributes = params[:lr]
      render 'add_lr_dispatch_trip'
    end
  end

  def get_lr_number_scan
    if @manifest.present? && @manifest.allow_lr_creation?
      @consignment = @manifest.build_consignment_for_static_route
      add_lines_to_consignment(@consignment, @manifest)
    end    
    render 'lr', number: params[:number]
    # redirect_to assign_vehicle_driver_mobile2_manifest_path(id: @manifest, vehicle_number: params[:vehicle_number])
  end
  def update_close_form
    @challan = @manifest.try(:challan)
    @challan.build_transport_order_extension if @challan && @challan.try(:transport_order_extension).blank?
  end

  def update_close
    if  @manifest.can_be_close_trip? && @manifest.raise_seal_number_unload_events(true, false, @challan.try(:seal_number), current_user.facility.name) &&
       @manifest.close_trip_manual(params[:challan], params[:closure_data])
      flash[:notice] = "Successfully closed Trip"
    else
      flash[:warning] = "Unable to close Trip# #{@manifest.try(:number)}"
    end
    redirect_to mobile2_manifests_path(name: 'deliveries')
  end  

  def vehicle_arrived_event_form
    @document = @manifest.challan
    @event = build_new_event(@document)
    @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@document.class.name, Event::VEHICLE_PLACED).try(:id)
  end

  def create_vehicle_arrived_event
    event  = @manifest.challan.events.build
    if event.update_attributes(params[:event])
      flash[:warning] = "Successfully Event Generated"
      redirect_to mobile2_manifests_path
    else
      flash[:warning] = "Invalid Event Date"
      redirect_to event_form_mobile2_manifest_path(@manifest)
    end
  end

  def attachments
      if params.try(:[], :manifest)['document'].present?
        @manifest.attachments.create!(params[:manifest])
      end   
        redirect_to trip_details_mobile2_manifest_path(id: @manifest)
   end 

  def parse_image_data(base64_image)
    base64_image = base64_image.split(",")
    referer, filename, org_content_type, attr_name, = base64_image[0..3]
    base64_image = base64_image[4..-1].join(',')
    in_content_type, encoding, string = base64_image.split(/[:;,]/)[1..3]
    ref = referer.gsub!('update', 'record')
    @referer = ref.presence || referer
    @tempfile = Tempfile.new(filename)
    @tempfile.binmode
    @tempfile.write Base64.decode64(string)
    @tempfile.rewind
    content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
    headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"
    extension = content_type.match(/gif|jpeg|png/).to_s
    ActionDispatch::Http::UploadedFile.new({
      headers: headers,
      tempfile: @tempfile,
      content_type: content_type || org_content_type,
      filename: filename
    })
  end

  def lane_service_list
    provided_service_option_id = @service_provider.default_service_option_id(params[:lane_id])
    pso = ProvidedServiceOption.find_by_id provided_service_option_id if provided_service_option_id.present?
    ftl_pso_list = [[pso.name, pso.id]] if pso.present?
    lane = current_company.lanes.find_by_id params[:lane_id]
    if lane
      ftl_pso_list = lane.ftl_provided_service_option_list unless ftl_pso_list.present?
      shipper_list = []
      if lane.vehicle_request_only
        if lane.shipper.present?
          shipper_list << lane.shipper.name << lane.shipper.id
        else
          shipper_list = current_company.primary_customer_name_list.unshift(['Select Shipper',""])
        end
      end
    end
    if !ftl_pso_list.blank? || !shipper_list.blank?
      render json:  {ftl_pso_list: ftl_pso_list, shipper_list: shipper_list}
    else
      render json:  false
    end
  end

  def fetch_generic_trip_org_dest
    cat_code = @current_company.category_codes.find_by_category_and_name(TRIP_TYPE, params["trip_type"])

    lane = current_company.lanes.find_by_id(params[:lane_id]) if cat_code.present? && cat_code.is_generic_type?
  
    if lane.present?
      if lane.origin.is_a?(City)
       org_city, org_state, is_org_facility = [lane.origin.name, lane.origin.state, false]
      elsif lane.origin.is_a?(Facility) && !lane.origin_region?
       org_city, org_state, is_org_facility = [lane.origin.city, lane.origin.state, true]
      else
       org_city, org_state, is_org_facility = [lane.origin_city, lane.origin_state, false]
      end

      if lane.destination.is_a?(City)
        dest_city, dest_state, is_dest_facility = [lane.destination.name, lane.destination.state, false]
      elsif lane.destination.is_a?(Facility) && !lane.destination_region?
        dest_city, dest_state, is_dest_facility = [lane.destination.city, lane.destination.state, true]
      else
        dest_city, dest_state, is_dest_facility = [lane.destination_city, lane.destination_state, false]
      end
  
      render json: {is_generic: true,
                    org_city: org_city, dest_city: dest_city,
                    org_state: org_state, dest_state: dest_state,
                    is_org_facility: is_org_facility, is_dest_facility: is_dest_facility,
                    any_location_in_origin_state: lane.any_location_in_origin_state,
                    any_location_in_destination_state: lane.any_location_in_destination_state}
    else
      render json: {is_generic: false}
    end
  end

  def fetch_valid_lanes_for_trip_type
    cat_code = @current_company.category_codes.find_by_category_and_name(TRIP_TYPE, params["trip_type"])
    if cat_code.nil? || !cat_code.is_generic_type?
      lanes_list = @current_user.pickup_line_haul_planner_lane_list
    else
      generic_lanes = @current_user.fetch_user_subscribed_generic_lanes
      lanes_list = generic_lanes.map{|l| [l.name, l.id]}
      lanes_list = lanes_list.selectify("Lane") if lanes_list.size > 1
    end

    render json: {lanes_list: lanes_list}
  end

  def add_lr_contents_to_consignment
    pso = ProvidedServiceOption.find_by_id(params[:pso_id])
    products = []
    products = pso.service_products.map(&:product).compact if pso.present?
    render json: {lr_contents: products}
  end

  def first_step_errors
    if @manifest&.lrs.present?
      errors = @manifest.challan.nil? ? ["Please procure the trip to proceed"] : @manifest.lrs.map{|lr| lr.first_step_lr_errors}.flatten.uniq
      facility_ids = current_user.facility_ids
      if errors.flatten.blank? && !@manifest.can_be_dispatched?(facility_ids)
        errors = ["Trip cannot be dispatched"]
      end
    elsif @manifest&.lrs.blank?
      errors = ["No consignments attached"]
    end
    render json: {id: @manifest.number, message: errors.safe_join_for_html(', ')}
  end

  private

  def get_manifest
    @manifest = current_company.manifests.find_by_id(params[:id])
    @challan = @manifest.try(:challan)
  end

  def get_lr_or_manifest
    return if params[:number].nil?
    company = current_user.company
    if params[:toggler] == "Trip"
      @event_for = Manifest.where(number: params[:number], service_provider_id: company.id).compact.first
    else
      @event_for = current_user.search_consignment_by_number(params[:number]).to_a.compact.first
    end
  end

  def get_service_provider
    @service_provider = current_company
  end 

  def init_manifest_for_input(action_view)
  end

  def form_challan_params
    d1 = Driver.where("company_id is null AND mobile_number like ?", "%#{params[:driver1_mobile_number]}").last if params[:driver1_mobile_number].present?
    d2 = Driver.where("company_id is null AND mobile_number like ?", "%#{params[:driver2_mobile_number]}").last if params[:driver2_mobile_number].present?
    params[:challan]={}
    params[:challan][:driver1_id]= d1.id if d1.present?
    params[:challan][:driver2_id]= d2.id if d2.present?
    params[:challan][:attr_gps_device_id] = params[:attr_gps_device_id] if params[:attr_gps_device_id].present?
    # params[:manifest][:vehicle_number] = params[:vehicle_number]
  end

  def find_or_create_vehicle(number)
    if number.present?
      v = Vehicle.find_by_registration_number(number)
      subscribed_vehicle = v.subscribed_vehicles.where(company_id: current_company_id).last if v.present?
      raise ShipxException.new("Vehicle #{v.registration_number} is on Hold.", self) if subscribed_vehicle.present? && subscribed_vehicle.holds.present?
      requested_truck_category = params[:manifest][:truck_category_id]
      v ? v : Vehicle.create!(registration_number: number, truck_category_id: requested_truck_category, company_id: current_company.id)
    end
  end

  def create_challan
    Challan.transaction do        
      challan = current_company.build_document_from_procurement_response(@response)
      challan.provided_service_option_id = challan.service_provider.default_provided_service_option_for(@manifest.service_option, @manifest.service_option) if challan.provided_service_option_id.blank? || @manifest.service_option_id != challan.provided_service_option.try(:service_option_id)
      attrs = params[:challan].merge({request_id: @response.try(:request_id), due_date: Time.current})
      attrs[:attr_vehicle_number] = params[:vehicle_number]
      challan.assign_attributes(attrs)
      challan.create_and_propagate!
      challan.create_or_update_transport_order_extension!(vendor_pan_number: params["toe"]["pan_number"]) if params["toe"]["pan_number"].present?
      challan
    end
  end

  def find_or_create_driver(name, license_number, mobile_number,country_code)
    mobile_number = TranstechHelper.normalize_phone(mobile_number,false,country_code)
    if name.present? && (license_number.present? || mobile_number.present?)
      d = Driver.where("company_id is null").where(mobile_number: mobile_number).last if mobile_number.present?
      if d &&  d.name.downcase != name.downcase
        raise "The number is already associated with driver #{d.name}. Do you want to continue ?"
      elsif d
        d.license = license_number if license_number.present? && d.license != license_number
        d.save! if d.changed?
        d
      else
        d = Driver.create!(:name => name, :mobile_number => mobile_number,:country_code => country_code, :license => license_number)
      end
      #testcase 1 
      #d.send_later(:driver_subscription, [current_company_id, params[:service_provider_id]])
      #sidekiq
      
      if SidekiqWorker.is_worker_active?(DriverSubscriptionWorker)
        Rails.logger.info("manifests-mobile2-controller---DriverSubscriptionWorker---")
        DriverSubscriptionWorker.perform_async(d.id, current_company_id, params[:service_provider_id])
      else
        Rails.logger.info("manifests-mobile2-controller---driver_subscription---")
        d.send_later(:driver_subscription, [current_company_id, params[:service_provider_id]])
      end  
      d
    end
  end
  
  def create_procurement_request
    Quote.transaction do
      procurement_request = @manifest.procurement_request.presence || @manifest.build_new_procurement_request
      procurement_request.can_request_create_responses = false
      procurement_request.current_user = current_user
      procurement_request.save!
      if procurement_request.is_a?(Quote) &&  procurement_request.permissions.blank?
        procurement_request.initialize_permissions
        procurement_request.permissions.map(&:save)				  
      end
      procurement_request
    end
  end

  def create_procurement_response
    Challan.transaction do
      service_provider = ServiceProvider.find_by_id(params[:service_provider_id]) if params[:service_provider_id].present?
      create_procurement_request if @manifest.try(:truck_category_id).present? && @manifest.procurement_request.nil?
      @manifest.procurement_request.update_attributes!(truck_category_id: @manifest.truck_category_id) if @manifest.try(:truck_category_id).present?
      procurement_request = @manifest.procurement_request
      @response = procurement_request.book_response_now(service_provider)
      create_challan if @response.present?
    end
  end

  def form_lr_params
    if params[:lr][:consignor_address_id].present?
      params[:lr][:consignor_address_name] = Facility.find(params[:lr][:consignor_address_id]).try(:name)
      params[:lr][:consignor_company_id] = Facility.find(params[:lr][:consignor_address_id]).try(&:company_id)
    end

    if params[:lr][:consignee_address_id].present?
      params[:lr][:consignee_address_name] = Facility.find(params[:lr][:consignee_address_id]).try(:name)
      params[:lr][:consignee_company_id] = Facility.find(params[:lr][:consignee_address_id]).try(&:company_id)
    end
    pso = @manifest.lane.lane_services.map(&:provided_service_option)

    params[:lr][:provided_service_option_id] = (params.try(:[], :lr).try(:[], :provided_service_option_id).presence) || (pso&.detect(&:is_part_load_service?).presence || @manifest.provided_service_option || nil).try(:id)
    params[:lr][:truck_category_id] = @manifest.try(:truck_category_id) if pso&.detect(&:is_full_load_service?).present?
    # params[:lr][:provided_service_option_id] = (@manifest.lane.lane_services.map(&:provided_service_option).detect(&:is_part_load_service?).presence || pso.detect(&:is_full_load_service?).presence || nil).try(:id)
    params[:lr][:service_provider_id] =  @manifest.try(:service_provider_id)
    params[:lr][:lr_contents_attributes].reject {|k,v| v['units'] == ""} if params[:lr][:lr_contents_attributes].present?
    params[:lr][:weight] = params[:lr][:lr_contents_attributes].values.count {|v| v['unit_weight']} if params[:lr][:weight].empty?      
  end
  def get_or_build_procurement
    pr = @manifest.procurement_request
    Manifest.transaction do
      if pr.present? && pr.requires_reprocurement?
        pr.destroy
        pr = nil
      end

      if pr.blank?
        Quote.transaction do
          pr = @manifest.build_new_procurement_request
          pr.can_request_create_responses = false
          pr.current_user = current_user
          pr.save
          pr
        end
      end
      pr
    end
  end

  def add_lines_to_consignment(consignment, manifest)
    return unless manifest.present? && consignment.present?
    if (manifest.get_primary_service_provider_for_outsourced_lr_creation.presence || manifest.lane.company_group_holder) && manifest.can_create_outsourced_lr_with_secondary?
      _company = manifest.get_primary_service_provider_for_outsourced_lr_creation.presence || manifest.lane.company_group_holder
      sp_service_option_ids = manifest.lane.provided_service_options.map(&:service_option_id)
      psos = _company.provided_service_options.where('service_option_id in (?)', sp_service_option_ids).select{|pso| pso.is_part_load_service? }
      pso = psos.detect(&:is_part_load_service?).presence || manifest.provided_service_option.presence
    else
      psos = manifest.lane.lane_services.map(&:provided_service_option)
      pso = psos&.detect(&:is_part_load_service?).presence || @manifest.provided_service_option.presence
    end
    products = pso.service_products.map(&:product).compact if pso.present?
    products.map{|p| consignment.lr_contents.new({product_id: p.id, product_name: p.name, unit_type: p.unit_type, length: p.length, width: p.width, height: p.height, weight_input: p.unit_weight, weight_measure: p.unit_weight_measure, uom: p.uom})}
  end

  def filter_manifests(manifests, search_term)
    search_str = search_term.likefy
    vehicle_number_search = manifests.where("manifests.vehicle_number like ? OR manifests.number like ? OR manifests.reference_number like ?", search_str, search_str, search_str)
    if vehicle_number_search.blank?
      lane_ids = Lane.where("name like ?", search_str).map(&:id)
      lane_name_search = manifests.where(lane_id: lane_ids)
      lane_name_search
    else
      vehicle_number_search  
    end  
  end

end
