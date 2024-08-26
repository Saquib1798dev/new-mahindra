class Mobile2::VehicleAvailabilitiesController < Mobile2::Mobile2Controller
  layout 'mobile2'
   before_action :only => [:new, :enter_vehicle_detail_form, :get_list_of_approvals, :get_vehicle_details, :get_checkin_vehicle_details, :get_driver_if_exist, :update_checkin_details,
    :allow_check_in_for_approved_vehicle, :register_new_vehicle_form, :update_new_vehicle_details] {|c|  c.authorize_filter(:can_record_gate_check_in) }
   before_action :only => [:vehicle_check_out, :vehicle_check_out_form, :update_checkout_details] {|c|  c.authorize_filter(:can_record_gate_check_out) }
   before_action :get_facility,              :only => [:get_gate_details_for_facility, :get_check_out_gate_details_for_facility]
 

  def new
    @vehicle_check_in = VehicleAvailability.new(gate_id: params[:gate_id])
  end

  def vehicle_check_out
    @vehicle_check_out = VehicleAvailability.new(gate_id: params[:gate_id])
  end

  def vehicle_check_out_form
    if params["id"].blank?
      attrs = params[:vehicle_availability].presence || params
      if attrs.present?
       @facility = current_user.facilities.find_by_id(attrs[:available_at_facility_id].presence || current_user.primary_facility.try(:id))
       @gate = @facility.gates.find_by_id(attrs[:gate_id]) if @facility.present? && attrs[:gate_id].present?
      end
      @vehicle_check_out = VehicleAvailability.new(available_at_facility_id: @facility.try(:id), gate_id: attrs[:gate_id], vehicle_number: params[:vehicle_number])
    else
      @vehicle_check_out = VehicleAvailability.where(id: params["id"]).last
    end
    @check_lists  = current_user.get_checklists_for("Gate CheckOut",current_user).first
    @list_details = CheckListHeader.find(@check_lists.try(:id)).check_list_header_details.where(status:'Active') if @check_lists.present?
  end

  def enter_vehicle_detail_form
    if params["id"].blank?
      attrs = params[:vehicle_availability].presence || params
      if attrs.present?
       @facility = current_user.facilities.find_by_id(attrs[:available_at_facility_id].presence || current_user.primary_facility.try(:id))
       @gate = @facility.gates.find_by_id(attrs[:gate_id]) if @facility.present? && attrs[:gate_id].present?
      end
      @vehicle_check_in = VehicleAvailability.new(available_at_facility_id: @facility.try(:id), gate_id: attrs[:gate_id], vehicle_number: params[:vehicle_number])
    else
      @vehicle_check_in = VehicleAvailability.where(id: params["id"]).last
    end

   @check_list = current_user.get_checklists_for("Gate CheckIn",current_user).first
   @list_details = CheckListHeader.find(@check_list.try(:id)).check_list_header_details.where(status:'Active') if @check_list.present?
  end


  def get_list_of_approvals
    if params[:vehicle_num].present?
     @vehicle_check_ins = filter_list_of_approvals(params[:vehicle_num])
    else
     @vehicle_check_ins = VehicleAvailability.where(status: VehicleAvailability::TASK_BASED_VEHICLE_CHECK_STATUS).where(available_at_facility_id: current_user.primary_facility.try(:id))
     @vehicle_check_ins = @vehicle_check_ins.where(gate_id: params["gate_id"]) if params["gate_id"].present? && params["from_vehicle_detail"].present?
     @vehicle_check_ins = @vehicle_check_ins.where("is_check_in IS NOT NULL") if params[:type] == "check_out"
     @vehicle_check_ins = @vehicle_check_ins.where("is_check_in IS NULL") if params[:type] == "check_in"
     @vehicle_check_ins = @vehicle_check_ins.where(updated_at: 2.day.ago..Time.now)
     @gate_id = params["gate_id"] if params["gate_id"].present?
     @from_vehicle_detail = params["from_vehicle_detail"] if params["from_vehicle_detail"].present?
     @type = params[:type] if params[:type].present?
    end
  end
  
  def get_vehicle_details
     vehicle_number = params[:vehicle_number]
    if vehicle_number.present?
      vehicle = Vehicle.find_by_registration_number(Vehicle.sanitize(vehicle_number))
   
        if vehicle.present?
          render json: { vehicle_id: vehicle.id, truck_category_id: vehicle.truck_category_id, vehicle_type: vehicle.truck_category_name, sent_by: vehicle.service_provider.try(:name), 
            manifest_number: vehicle.last_active_trip.try(:number), service_provider_id: vehicle.service_provider.try(:id), last_inspected_status: vehicle.try(:subscribed_vehicle_for, current_company)&.inspection_status, document_status: vehicle.document_status, document_status_detail: vehicle.document_status_detail,
            driver1_mobile_number: vehicle.driver_mobile_number }
        else
          render json:  false
        end
    else
      render json:  false
    end
  end

  def get_checkin_vehicle_details
    vehicle_number = params[:vehicle_number]
    if vehicle_number.present?
      vehicle_availability = VehicleAvailability.find_by_vehicle_number(Vehicle.sanitize(vehicle_number))
        if vehicle_availability.present?
          date = formatted_date2(vehicle_availability.checkin_time, true)
          is_check_in = vehicle_availability.is_check_in
          aadhar_number = vehicle_availability.driver&.masked_aadhar_number.presence || '--'
          country_code = TranstechHelper.get_country_code(vehicle_availability&.driver_mobile_number)
          render json: { vehicle_id: vehicle_availability.vehicle.id, check_in_time: date, driver_name: vehicle_availability.driver_name, driver_mobile_number: vehicle_availability.driver_mobile_number, driver_country_code: country_code, driver_license_number: vehicle_availability.driver_license_number.presence || '--', driver_aadhar_number: aadhar_number, is_check_in: is_check_in }
        else
          render json:  false
        end
    else
      render json:  false
    end
  end

  def get_driver_if_exist
    drivers = Driver.where("company_id is null")
    d = drivers.where("mobile_number like ?", "%#{params[:driver1_mobile_number]}").last if params[:driver1_mobile_number].present? && params[:driver1_mobile_number].length > 5
    country_code = TranstechHelper.get_country_code(d.try(:mobile_number)) if d.present?
    aadhar_number = d&.masked_aadhar_number.presence || '--'
    if d
      render json: { driver: d ,country_code: country_code, aadhar_number: aadhar_number }
    else
      render nothing: true
    end
  end

  def update_checkin_details
    v = Vehicle.find_by_id_or_number(params[:vehicle_availability][:vehicle_number])
    manual_rejected = params[:manual_rejected]
    check_list_values = params[:checklist_acceptable_values]

    hold = v.subscribed_vehicle_for(current_company).try(:holds) if v.present?
    check_in_attrs      = get_attributes_for_vehicle_check_in(params, v, manual_rejected, check_list_values)

    if v.present? && hold.present?
     flash[:warning] = "Vehicle #{v.registration_number} is on Hold(#{hold.last.try(:hold_type).try(:hold_type)})"
    else
      begin
        dl_attachment_attrs = get_attributes_for_dl_attachment
       if v.vehicle_availability.present? && v.vehicle_availability.status == VehicleAvailability::VEHICLE_REGISTERED
        v_in_out = v.vehicle_availability
        v_in_out.update_attributes!(check_in_attrs)
       else
        v_in_out = v.record_availability!(check_in_attrs)
       end
        v_in_out.attachments.create!(dl_attachment_attrs) if dl_attachment_attrs.present?
      rescue Exception => exception
        flash[:warning]   = "#{exception}"
        @vehicle_check_in = VehicleAvailability.new(check_in_attrs)
        v_in_out = nil

        @check_list = current_user.get_checklists_for("Gate CheckIn",current_user).first
        @list_details = CheckListHeader.find(@check_list.try(:id)).check_list_header_details.where(status:'Active') if @check_list.present?
      end
      if v_in_out.present?
        if v_in_out.status == VehicleAvailability::GATE_CHECK_IN_ALLOWED
          description = "Gate check-in Vehicle #{v_in_out.vehicle_number} - Mobile"
          v.last_active_trip.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(v.last_active_trip.class.name, Event::GENERAL).try(:id),
                           :occurred_at => Time.current,
                           :event_location => v.vehicle_availability.available_at_facility.try(:full_name),
                           :reported_by => current_user.try(:name),
                           :description => description
                          ) if v.last_active_trip.present? && v.last_active_trip.is_a?(Manifest)
           params[:response_type_id] = v.try(:id)
           CheckListResponseHeader.create_or_check_list_response(params.to_h)
           flash[:success] = "Successful. Gate in allowed for vehicle #{v.vehicle_number}."
        elsif v_in_out.status == VehicleAvailability::GATE_CHECK_IN_REJECTED
           v_in_out.record_event_for_vehicle_checkin_reject if manual_rejected.to_s == "true"
           flash[:warning] = "Rejected. Gate in not allowed for vehicle #{v.vehicle_number}."
        elsif v_in_out.status == VehicleAvailability::SENT_FOR_APPROVAL
           notes = get_vehicle_check_in_task_notes(params, v)
           v_in_out.create_ct_tasks(current_user, notes, "Gate CheckIn")
           v_in_out.update_attributes!(task_notes: notes)
           params[:response_type_id] = v.try(:id)
           CheckListResponseHeader.create_or_check_list_response(params.to_h)
           flash[:success] = "Vehicle #{v.vehicle_number} Sent For Approval"
        end
      end
    end
    if exception.present?
       @check_list = current_user.get_checklists_for("Gate CheckIn",current_user).first
       @list_details = CheckListHeader.find(@check_list.try(:id)).check_list_header_details.where(status:'Active') if @check_list.present?
       render :action => 'enter_vehicle_detail_form'
    else
     redirect_to enter_vehicle_detail_form_mobile2_vehicle_availabilities_path(available_at_facility_id: check_in_attrs[:available_at_facility_id], gate_id: check_in_attrs[:gate_id])
    end
  end

  def update_checkout_details
    v = Vehicle.find_by_id_or_number(params[:vehicle_availability][:vehicle_number])

    manual_rejected = params[:manual_rejected].presence || "false"
    auto_check_out = params[:auto_checkout].presence || "true"

    if auto_check_out.to_s == "true"
       status = VehicleAvailability::GATE_CHECK_OUT_ALLOWED
    elsif manual_rejected.to_s == "true"
       status = VehicleAvailability::GATE_CHECK_OUT_REJECTED
    elsif manual_rejected.to_s == "false" 
       status = VehicleAvailability::SENT_FOR_APPROVAL
    else
       status = VehicleAvailability::GATE_CHECK_OUT_ALLOWED
    end

    if v.blank?
      flash[:warning] = "Vehicle #{params[:vehicle_availability][:vehicle_number]} not registered"
    elsif v.vehicle_availability.blank?
      flash[:warning] = "Vehicle #{v.registration_number} not checked in"
    elsif v.vehicle_availability.status == VehicleAvailability::SENT_FOR_APPROVAL && v.vehicle_availability.is_check_in?
      flash[:warning] = "Vehicle #{v.registration_number} is already in waiting list"
    elsif v.vehicle_availability.available_at_facility_id != params[:vehicle_availability][:available_at_facility_id] || ![VehicleAvailability::GATE_CHECK_OUT_REJECTED, VehicleAvailability::GATE_CHECK_IN_ALLOWED, VehicleAvailability::AVAILABLE, VehicleAvailability::BOOKED, VehicleAvailability::DISPATCHED].include?(v.vehicle_availability.status)
      flash[:warning] = "Vehicle #{v.registration_number} not checked in"
    elsif v.last_active_trip.present? && !v.last_active_trip.dispatched?
      flash[:warning] = "Trip not dispatched"
    else
      begin
      VehicleAvailability.transaction do

      if status == VehicleAvailability::GATE_CHECK_OUT_ALLOWED
          v.vehicle_availability.update_attributes!(status: status, is_check_in: nil)
          description = "Gate check-out Vehicle #{v.vehicle_number}"
          v.last_active_trip.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(v.last_active_trip.class.name, Event::GENERAL).try(:id),
                               :occurred_at => Time.current,
                               :event_location => v.vehicle_availability.available_at_facility.try(:full_name),
                               :reported_by => current_user.try(:name),
                               :description => description
                              ) if v.last_active_trip.present? && v.last_active_trip.is_a?(Manifest)
          trip = v&.last_active_trip
          event  = trip.events.where(event_location: v&.vehicle_availability&.available_at_facility.try(:full_name), description: description).last if trip.present?
          params[:response_type_id] = v.try(:id)
          CheckListResponseHeader.create_or_check_list_response(params.to_h)
          flash[:success] = "Successful. Gate check out for vehicle #{v.vehicle_number}."
      elsif status == VehicleAvailability::GATE_CHECK_OUT_REJECTED
          v.vehicle_availability.update_attributes!(status: status)
          flash[:warning] = "Rejected. Gate check not allowed for vehicle #{v.vehicle_number}."
      elsif status == VehicleAvailability::SENT_FOR_APPROVAL
           v.vehicle_availability.create_ct_tasks(current_user, nil, "Gate CheckOut")
           params[:response_type_id] = v.try(:id)
           params[:response_type] = "Vehicle"
           CheckListResponseHeader.create_or_check_list_response(params.to_h)
           flash[:success] = "Vehicle #{v.vehicle_number} Sent For Approval for Gate CheckOut"
      end      
    end
      rescue Exception => e
       flash[:warning] = e.message
      end
    end
    redirect_to vehicle_check_out_form_mobile2_vehicle_availabilities_path(available_at_facility_id: params[:vehicle_availability][:available_at_facility_id], gate_id: params[:vehicle_availability][:gate_id])
  end

  def allow_check_in_for_approved_vehicle
    v = VehicleAvailability.find(params[:id])
    if v.present? && v.update_attributes!(status: VehicleAvailability::GATE_CHECK_IN_ALLOWED, is_check_in: true, checkin_time: Time.current)
      flash[:success] = "Successful. Gate in allowed for vehicle #{v.vehicle_number}."
    end
    redirect_to get_list_of_approvals_mobile2_vehicle_availabilities_path(type: "check_in")
  end

  def allow_check_out_for_approved_vehicle
    v = VehicleAvailability.find(params[:id])
    if v.present? && v.update_attributes!(status: VehicleAvailability::GATE_CHECK_OUT_ALLOWED, is_check_in: nil)
       description = "Gate check-out Vehicle #{v.vehicle_number}"
       v.vehicle.last_active_trip.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(v.vehicle.last_active_trip.class.name, Event::GENERAL).try(:id),
                               :occurred_at => Time.current,
                               :event_location => v.available_at_facility.try(:full_name),
                               :reported_by => current_user.try(:name),
                               :description => description
                              ) if v.vehicle.last_active_trip.present? && v.vehicle.last_active_trip.is_a?(Manifest)
      flash[:success] = "Successful. Gate Out allowed for vehicle #{v.vehicle_number}."
    end
    redirect_to get_list_of_approvals_mobile2_vehicle_availabilities_path(type: "check_out", gate_id: params[:gate_id], from_vehicle_detail: params[:from_vehicle_detail])
  end

  def register_new_vehicle_form
    @vehicle_check_in = VehicleAvailability.new(vehicle_number: params[:new_vehicle_number], available_at_facility_id: params[:facility_id], gate_id: params[:gate_id])
  end
 
  def update_new_vehicle_details
    attrs = params[:vehicle_availability]
    v = find_or_create_vehicle(attrs[:vehicle_number], attrs[:truck_category_id]) if attrs.present?

    check_in_attrs = fetch_attributes_for_new_vehicle_check_in(v, attrs)

    hold = v.subscribed_vehicle_for(current_company).try(:holds) if v.present?
    if v.present? && hold.present?
     attach_document(attrs, current_user, v)
      v_in_out = v.record_availability!(check_in_attrs)
      flash[:warning] = "Vehicle #{v.registration_number} is on Hold(#{hold.last.try(:hold_type).try(:hold_type)})"
      redirect_to enter_vehicle_detail_form_mobile2_vehicle_availabilities_path(available_at_facility_id: attrs[:available_at_facility_id], gate_id: attrs[:gate_id])
    else
      attach_document(attrs, current_user, v)
      flash[:success] = "Vehicle #{v.vehicle_number} registered Successfully."
      redirect_to enter_vehicle_detail_form_mobile2_vehicle_availabilities_path(vehicle_number: v.registration_number, available_at_facility_id: attrs[:available_at_facility_id], gate_id: attrs[:gate_id])
    end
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
    # for security we want the actual content type, not just what was passed in
    # content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
    content_type = MIME::Types.type_for("#{filename}").first.content_type
    headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"

    # we will also add the extension ourselves based on the above
    # if it's not gif/jpeg/png, it will fail the validation in the upload model
    extension = content_type.match(/gif|jpeg|png/).to_s
    ActionDispatch::Http::UploadedFile.new({
      headers: headers,
      tempfile: @tempfile,
      content_type: content_type || org_content_type,
      filename: filename
    })
  end

  def get_attributes_for_vehicle_check_in(attrs, vehicle, manual_rejected=false, check_list_values= true)
    _attrs = attrs["vehicle_availability"]
     Hash.new.tap do |hash|
      hash[:available_at_facility_id] = _attrs["available_at_facility_id"] if _attrs["available_at_facility_id"].present?
      hash[:gate_id]            = _attrs["gate_id"] if _attrs["gate_id"].present?
      hash[:vehicle_id]         = _attrs["vehicle_id"] if _attrs["vehicle_id"].present?
      hash[:vehicle_number]     = _attrs["vehicle_number"] if _attrs["vehicle_number"].present?
      hash[:is_empty]           = _attrs["is_empty"] if _attrs["is_empty"].present?
      hash[:truck_category_id]  = _attrs["truck_category_id"] if _attrs["truck_category_id"].present?
      hash[:service_provider_id]     = _attrs["service_provider_id"].presence || _attrs["vendor_id"].presence
      hash[:manifest_or_challan_number]     = _attrs["manifest_or_challan_number"] if _attrs["manifest_or_challan_number"].present?
      hash[:document_status]     = _attrs["document_status"] if _attrs["document_status"].present?
      hash[:vehicle_health_status]     = _attrs["vehicle_health_status"] if _attrs["vehicle_health_status"].present?
      hash[:odometer_reading]     = _attrs["odometer_reading"] if _attrs["odometer_reading"].present?
      hash[:vehicle_health_status]     = _attrs["vehicle_health_status"] if _attrs["vehicle_health_status"].present?
      driver = find_driver(attrs["driver1_mobile_number"], attrs["driver1_country_code"]) if attrs["driver1_mobile_number"].present? &&  attrs["driver1_country_code"].present?
      hash[:driver_id] = driver.try(:id) if driver.present?
      hash[:reason_for_reject] = _attrs["reason_for_reject"] if _attrs["reason_for_reject"].present?
      hash[:driver_license_number] = driver.try(:license) if driver.present?
      hash[:available_date] = Time.current
      hash[:driver_license_valid] = _attrs["driver_license_valid"] if _attrs["driver_license_valid"].present?
      status = get_status(_attrs, vehicle, manual_rejected, check_list_values)
      hash[:status] = status
      hash[:creator_company_id] = current_company_id
      if status == VehicleAvailability::GATE_CHECK_IN_ALLOWED
       hash[:is_check_in] = true
       hash[:checkin_time]= Time.current
      end
    end
  end

  def fetch_attributes_for_new_vehicle_check_in(vehicle, attrs)
    Hash.new.tap do |hash|
      hash[:available_at_facility_id] = attrs["available_at_facility_id"] if attrs["available_at_facility_id"].present?
      hash[:gate_id]            = attrs["gate_id"] if attrs["gate_id"].present?
      hash[:vehicle_id]         = vehicle.try(:id)
      hash[:vehicle_number]     = vehicle.try(:registration_number)
      hash[:truck_category_id]  = vehicle.try(:truck_category_id)
      hash[:service_provider_id]= current_company_id
      hash[:available_date]     = Time.current
      hash[:status] = VehicleAvailability::PENDING_REGISTRATION
    end
  end

  def get_gate_details_for_facility
    gates = @facility.gates.select(&:check_in_allowed?) if @facility.present?
    gates = gates.map { |g| [g.name, g.id] } if @facility.present?
    render :json=> { data: gates  }
  end

  def get_check_out_gate_details_for_facility
    gates = @facility.gates.select(&:check_out_allowed?) if @facility.present?
    gates = gates.map { |g| [g.name, g.id] } if @facility.present?
    render :json=> { data: gates  }
  end

  def get_attributes_for_dl_attachment
    attrs = params["vehicle_availability"]["dl_document"]
    resized_document = parse_image_data(params[:images].first) if params[:images].present?
    document = resized_document.presence ||  attrs[:document].presence
    return unless document.present?
    return {document: document , document_type: attrs[:document_type]}
  end

  def find_driver(mobile_number,country_code)
     mobile_number = TranstechHelper.normalize_phone(mobile_number, false,country_code)
     Driver.where(mobile_number: mobile_number).last if mobile_number.present?
  end

  def get_status(attrs, vehicle, manual_rejected, check_list_values)
    facility = current_user.subscribed_facilities.where(id: attrs["available_at_facility_id"]).last
    allow_check_in_for_subsequent_facilities = vehicle.can_allow_check_in_for_subsequent_facilities(attrs["available_at_facility_id"])

    return VehicleAvailability::GATE_CHECK_IN_ALLOWED if allow_check_in_for_subsequent_facilities

    unless facility.try(:allow_vehicles_not_assigned_to_trip?) || vehicle.last_active_trip.present?
     if facility.try(:allow_users_to_reject_gate_check_in?) 
      return VehicleAvailability::GATE_CHECK_IN_REJECTED
     elsif manual_rejected.to_s == "true"
      return VehicleAvailability::GATE_CHECK_IN_REJECTED
     elsif manual_rejected.to_s == "false" && check_list_values == "false"
      return VehicleAvailability::SENT_FOR_APPROVAL
     elsif check_list_values == "false"
      return VehicleAvailability::GATE_CHECK_IN_REJECTED
     else
      return VehicleAvailability::SENT_FOR_APPROVAL
     end
    end

    if attrs["vehicle_health_status"] == "Failed" || attrs["document_status"] == "Expired" || attrs["driver_license_valid"] == "false" || check_list_values == "false"
      if facility.try(:allow_users_to_reject_gate_check_in?)
        VehicleAvailability::GATE_CHECK_IN_REJECTED
      elsif manual_rejected.to_s == "true"
        return VehicleAvailability::GATE_CHECK_IN_REJECTED
      elsif manual_rejected.to_s == "false" && check_list_values == "false"
         VehicleAvailability::SENT_FOR_APPROVAL
      else
        VehicleAvailability::SENT_FOR_APPROVAL
      end
    else
       VehicleAvailability::GATE_CHECK_IN_ALLOWED
    end
  end

  def get_vehicle_check_in_task_notes(attrs, vehicle)
    _attrs = attrs["vehicle_availability"]
    notes_array = []
    notes_array << "Vehicle inspection failed"     if _attrs["vehicle_health_status"] == "Failed"
    notes_array << "Check document status"         if _attrs["document_status"] == "Expired"
    notes_array << "Check Driver's license"        if _attrs["driver_license_valid"] == "false"
    notes_array << "Vehicle Not assigned to trip"  if vehicle.last_active_trip.blank?
    notes_array.join(", ")
  end

  private

  def get_facility
    @facility = current_user.employed_by.facilities.find(params[:facility_id]) if params[:facility_id].present?
  end

  def find_or_create_vehicle(number, truck_category_id)
    if number.present?
      v = Vehicle.find_by_registration_number(number)
      v ? v : Vehicle.create!(registration_number: number, truck_category_id: truck_category_id, company_id: current_company_id)
    end
  end

  def attach_document(attrs, user, vehicle)
    attach_attrs = []
    if attrs[:rc_book].present?
      resized_document = parse_image_data(params[:rc_images].first) if params[:rc_images].present?
      document = resized_document.presence ||  attrs[:rc_book][:document].presence
      attach_attrs << {document: document , document_type: attrs[:rc_book][:document_type]} if document.present?
    end
    if attrs[:fitness_certificate].present?
      fc_resized_document = parse_image_data(params[:fc_images].first) if params[:fc_images].present?
      fc_document = fc_resized_document.presence ||  attrs[:fitness_certificate][:document].presence
      attach_attrs << {document: fc_document , document_type: attrs[:fitness_certificate][:document_type]} if fc_document.present?
    end
    if attrs[:Insurance].present?
      ins_resized_document = parse_image_data(params[:ins_images].first) if params[:ins_images].present?
      ins_document = ins_resized_document.presence ||  attrs[:Insurance][:document].presence
      attach_attrs << {document: ins_document , document_type: attrs[:Insurance][:document_type]} if ins_document.present?
    end
    if attrs[:pollution_control].present?
      pc_resized_document = parse_image_data(params[:pc_images].first) if params[:pc_images].present?
      pc_document = pc_resized_document.presence ||  attrs[:pollution_control][:document].presence
      attach_attrs << {document: pc_document , document_type: attrs[:pollution_control][:document_type]} if pc_document.present?
    end
    attach_attrs.each do |aa| vehicle.attachments.create!(aa) end
  end

  def filter_list_of_approvals(search_term)
    search_str = search_term.likefy
    va = VehicleAvailability.where(available_at_facility_id: current_user.primary_facility.try(:id), status: VehicleAvailability::TASK_BASED_VEHICLE_CHECK_STATUS)
    list_of_approvals = va.where("vehicle_availabilities.vehicle_number like ?", search_str) if va.present?
    list_of_approvals.present? ? list_of_approvals : []
  end
  
end
