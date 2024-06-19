class Integration::ConsignmentsController < Integration::IntegrationsController
  #ssl_required :create, :show, :detail, :deliver, :deliveryAttempt, :attach, :track, :list
  before_filter :authenticate_api_user, :except => [:show, :track]
  before_filter :only => [:create, :assign_invoice, :hold, :release, :pickup, :deliver, :resend_otp, :pickup_attempt,
                          :deliveryAttempt, :attach, :delivery_slots, :delivery_update_slot, :record_payment,
                          :create_packages, :cancel] {|c| c.api_authorize_filter(:execute_consignment_manage_apis) }
  before_filter :only => [:show, :detail, :list, :positions, :get_packages,
                          :tracking_hash_url , :scan_and_deliver_lr ] {|c| c.api_authorize_filter([:execute_consignment_view_apis, :execute_consignment_manage_apis]) }
  before_filter :only => [:fetch_package_label] {|c| c.api_authorize_filter([:print_single_package_labels_from_app]) }
  before_filter :only => [:fetch_packages_for_lr] {|c| c.api_authorize_filter([:print_lr_package_labels_from_app]) }


  COPIABLE_ATTRIBUTES = [:consignment_value, 
                         :consignor_company_name, :consignor_company_id, :consignor_facility_name, :consignor_facility_code,
                         :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, 
                         :consignor_phone, :consignor_email, 
                         :consignee_company_name, :consignee_company_id, :consignee_facility_name, :consignee_facility_code,
                         :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, 
                         :consignee_phone, :consignee_email]


  MAPPED_ATTRIBUTES = { reference_number_1: :ref1, reference_number_2: :ref2, 
                        consignor_contact_name: :consignor_name, consignee_contact_name: :consignee_name }

  CREATE_ROOT_NODE_NAME = :consignment

  def create
    cu_company = current_company.is_a?(Shipper) ? ConsignmentImportHelper.get_service_provider_company(params[CREATE_ROOT_NODE_NAME], current_company) : current_company
    params[CREATE_ROOT_NODE_NAME]['shipper_id'] = current_company.try(:id) if current_company.is_a?(Shipper)
    if cu_company.present?
      shipper, lr_attrs, ci_attrs_arr , slot_id , slot_date = ConsignmentImportHelper.get_attributes_for_create(params[CREATE_ROOT_NODE_NAME], cu_company)
      lr_attrs[:created_through_message] = "API" if lr_attrs.present?
      Lr.transaction do
        consignment = ConsignmentImportHelper.create_consignments(shipper, lr_attrs, ci_attrs_arr, cu_company)
        consignment_type = get_consignment_type(params[CREATE_ROOT_NODE_NAME]["consignment_type"], current_company)
        consignment_risk_at = params[CREATE_ROOT_NODE_NAME]["risk"]
        consignment.create_or_update_transport_order_extension!({consignment_type: consignment_type, risk_at: consignment_risk_at.to_s.downcase}) if consignment_type.present? || consignment_risk_at.present?
        consignment.reload
        consignment.update_delivery_slot!({appointment_slot_date: slot_date.to_date, appointment_slot_id: slot_id.to_i})if slot_date.present? && slot_id.present?
        respond_to do |format|
          format.xml { render xml: consignment.to_xml(only: [:id], :methods => [:number, :status, :invoice_number] , root: 'consignment') }
          format.json { render json: consignment.to_json(only: [:id], :methods => [:number, :status, :invoice_number] , root: 'consignment') }
        end
      end
    else
      raise ActiveRecord::RecordNotFound, "Service Provider company input is blank or invalid!"
    end
  end

  def scan_and_deliver_lr
    consignment = current_user&.find_deliverable_consignment_by_number(params[:lr][:number]) if params[:lr][:number].present?
    if consignment.present? 
      message = validate_lr(consignment&.number, consignment)
      if message.present?
        raise ActiveRecord::RecordNotFound, "#{message}"
      else
        respond_to do |format|
          format.xml { render xml: scan_and_deliver_response_xml(consignment, params[:version]) }
          format.json { render json: scan_and_deliver_response_json(consignment, params[:version]) }
        end
      end
    else
      raise ActiveRecord::RecordNotFound, "Couldn't find consignment with number #{params[:lr][:number]}"
    end
  end

  def assign_invoice
    company, ci_attrs, consignments, is_add_only_do = ConsignmentImportHelper.get_attributes_for_assign_invoice(params[CREATE_ROOT_NODE_NAME], current_company)
    Lr.transaction do
      consignments = ConsignmentImportHelper.assign_invoice_for_consignments(company, consignments, ci_attrs, is_add_only_do) 
      respond_to do |format|
        format.xml { render xml: consignments.try(:first).to_xml(only: [:id, :number], :methods => [:status], root: 'consignment') }
        format.json { render json: consignments.try(:first).to_json(only: [:id, :number], :methods => [:status], root: 'consignment') }
      end
    end
  end

  def hold
    company, hold_attrs, consignments = get_attributes_for_hold(params[CREATE_ROOT_NODE_NAME])
    Lr.transaction do
      consignments = ConsignmentImportHelper.hold_consignment(company, hold_attrs, consignments)
      respond_to do |format|
        format.xml { render xml: consignments.try(:first).to_xml(only: [:id, :number], :methods => [:status], root: 'consignment') }
        format.json { render json: consignments.try(:first).to_json(only: [:id, :number], :methods => [:status], root: 'consignment') }
      end
    end
  end

  def release
    company, hold_attrs, consignments = get_attributes_for_hold(params[CREATE_ROOT_NODE_NAME])
    Lr.transaction do
      consignments = ConsignmentImportHelper.release_consignment(company, hold_attrs, consignments)
      respond_to do |format|
        format.xml { render xml: consignments.try(:first).to_xml(only: [:id, :number], :methods => [:status], root: 'consignment') }
        format.json { render json: consignments.try(:first).to_json(only: [:id, :number], :methods => [:status], root: 'consignment') }
      end
    end
  end

  def show
    @body_id = 'body-logged-out' if !current_user
    @consignment = Lr.find_by_tracking_hash(params[:id]) if params[:id].present? && params[:id].to_s.size > 10
    if @consignment.blank?
      raise ActiveRecord::RecordNotFound, "Consignment not found."
    else
      respond_to do |format|
        format.html
        format.xml  { render :xml => @consignment.to_xml }
      end
    end
  end

  def detail
    consignment = get_consignment_by_id(params)
    if consignment.present?
      respond_to do |format|
        format.xml { render xml: detail_response_xml(consignment) }
        format.json { render json: detail_response_json(consignment) }
      end
    else
      raise ActiveRecord::RecordNotFound, "Couldn't find consignment with ID=#{params[:id]}"
    end
  end

  def lr_dispatch
    consignment = get_consignment_by_id(params[:id].present? ? params : params[:event])
    consignment = get_consignment_by_number(params[:event]) unless consignment.present?
    raise ActiveRecord::RecordNotFound, "Consignment id/number field can't be blank ! " unless (params[:event]['number'].present? ||
                                                                   params[:id].present? || params[:event][:id].present? )


    if consignment.present?
      event_hash = get_dispatch_attribute(consignment)
      begin
        consignment.dispatch!(event_hash)
        respond_to do |format|
          format.xml  { render :xml => consignment.to_xml(only: [:id]) }
          format.json { render :json => consignment.as_json(only: [:id]) }
        end
      rescue Exception => e
        raise APIError.new(message: "#{e.to_s} ", status: APIError::RecordInvalid, code: "API00040")
      end
    else
      raise ActiveRecord::RecordNotFound, "Couldn't find consignment with #{params[:id].presence || params[:event][:number].presence || params[:event][:id]}"
    end
  end

  def track
    identifier = params[:lr][:number] if params[:lr].present?
    service_provider = params[:lr][:service_provider_id] if params[:lr].present?
    if service_provider.present? && identifier.present?
      consignment =  Lr.where(service_provider_id: service_provider).where(number: identifier).where('state != ?', Lr::CANCELED).last.try(:master_lr)
    elsif identifier.present?
      consignment =  Lr.where(number: identifier).where('state != ?', Lr::CANCELED).last.try(:master_lr)
    else
    end

    raise APIError.new(message: "Invalid consignment", status: APIError::RecordInvalid, code: "API00011") if consignment.blank?

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('pickup-expected-at', TranstechHelper.notify_date(rec.pickup_expected_at))
      op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_date))
      op[:builder].tag!('dispatch-hold-release-date', TranstechHelper.notify_date(rec.dispatch_hold_release_date))
      op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.delivered_at))
      op[:builder].tag!('display-eta', rec.show_revised_eta? ? (TranstechHelper.notify_date(rec.actual_current_eta).presence || "") : (TranstechHelper.notify_date(rec.actual_original_eta).presence || "")) # backward compatibility
    end

    lr_methods = [:number, :tracking_status, :display_original_eta, :display_current_eta, :provided_service_name, :invoice_number, :service_provided_by, :summary,
                   :consignee_company_name, :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin,
                   :consignor_company_name, :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin,
                   :dispatch_hold_status, :state]

    respond_to do |format|
      format.xml  { render :xml => consignment.to_xml(only: [:id], methods: lr_methods, procs: _proc, root: :lr) }
      format.json  { render :json => get_json_for_track(consignment, lr_methods) }
    end
  end

  def pickup
    from_lmd = params[:mobile_number].present? ? false : true
    if from_lmd
      consignment = @current_user.find_pickable_consignment_by_id(params[:id])
      params[:lr][:pickedup_through] = params[:lr][:pickedup_through].presence || 'DriverApp'
    else
      raise APIError.new(message: "Only_LMD_SUPPORTED")
    end
    validate_for_pickup(consignment, from_lmd)
    if consignment.present? 
      _attrs = pickup_attrs(params[:lr], consignment)
      begin
        Lr.transaction do
          consignment.consignment_invoice.destroy_all if consignment.draft? && consignment&.consignment_invoice.present?
          consignment.special_service_lines.destroy_all if consignment.draft? && !_attrs[:special_service_lines_attributes].nil?
          if consignment.record_pickup_and_save(@current_user, _attrs)
            respond_to do |format|
              format.xml { render xml: pickup_response_xml(consignment, from_lmd) }
              format.json { render json: pickup_response_json(consignment, from_lmd) }
            end
          else
            raise APIError.new(message: "Unable to record pickup")
          end
        end
      rescue Exception => e
        raise APIError.new(message: "#{e.to_s}", status: APIError::RecordInvalid, code: "API00040")     
      end
    else
      raise APIError.new(message: "Unable to record pickup")
    end
  end

  def deliver
    from_lmd = params[:mobile_number].present? ? false : true 
    skip_active_delivery_trip = params[:skip_active_delivery_trip].present? && params[:skip_active_delivery_trip] == "true" ? true : false
    if from_lmd
      consignment = @current_user.find_deliverable_consignment_by_id(params[:id])
      consignment = @current_user.find_deliverable_consignment_by_number(params[:lr][:number]) if consignment.blank? && params[:lr][:number].present?
    else
      consignment = get_driver_and_consignment_details(params[:mobile_number], params[:id].to_i, params[:lr][:number])
      params[:lr][:delivered_through] = params[:lr][:delivered_through].presence || 'VehicleTrackingApp'
    end
    raise APIError.new(message:"Incorrect OTP for consignment. Please retry") if params[:version] == "2"  && consignment&.otp_mandatory && !params[:lr][:otp] == consignment&.last_active_manifest_lr&.otp
    Lr.transaction do
      master_lr = consignment.try(:display_package_items).try(:first).try(:lr)
      master_lr.update_packages_delivered!(params[:lr][:labels].select{|_rec| _rec["is_short"] == "false" || _rec["is_delivered"] == "true"}) if master_lr.present? && consignment&.delivery_by_package_scan? && params[:lr][:labels].present? 
      if params[:lr][:reason_for_delay_code].present?
        params[:lr][:reason_for_delay_code_id] = CategoryCode.where(name: params[:lr][:reason_for_delay_code], category: REASON_FOR_DELAY, company_id: CategoryCode.category_code_companies(current_company.id)).first&.id
        raise APIError.new(message: "Invalid Reason code for delivery delay", status: APIError::RecordInvalid, code: "API00011") if params[:lr][:reason_for_delay_code_id].blank?
      end
      validate_for_delivery(consignment, from_lmd, params[:lr], skip_active_delivery_trip)
      consignment.record_delivery(delivery_attrs(params[:lr], consignment))
    end
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('delivery_feedback_required', rec.master_lr.try(:delivery_feedback_required?) && !rec.master_lr.try(:delivery_feedback_recorded?))
      op[:builder].tag!('can_deliver_to_pay_without_payment', @current_user.can_deliver_to_pay_without_payment?(rec) )
    end
    xml_data = consignment.to_xml(only: [:id, :number], procs: _proc, methods: [:delivery_verification_code], root: :lr)
    render_response(xml_data)
  end

  def resend_otp
    from_lmd = params[:mobile_number].present? ? false : true
    if from_lmd
      consignment = @current_user.find_deliverable_consignment_by_id(params[:id])
    else
      raise APIError.new(message: "Only_LMD_SUPPORTED")
    end
    raise APIError.new(message:"Incorrect consignment", status: APIError::RecordInvalid, code: "API00011") unless consignment.present?
    raise APIError.new(message: "Consginee phone number not available", status: APIError::RecordInvalid, code: "API00011") unless consignment.consignee_phone.present?
  # Need to throttle otp request to avoid killing sms credits.
    raise APIError.new(message:"Last trip is not active", status: APIError::RecordInvalid, code: "API00011")  unless consignment.last_active_manifest_lr.present?
    raise APIError.new(message:"Unable to generate otp", status: APIError::RecordInvalid, code: "API00011")  unless consignment.last_active_manifest_lr.generate_otp
    hashed_otp = consignment.last_active_manifest_lr.hashed_otp
    data = {status: 200, message: "OTP sent to #{TranstechHelper.obscure_normalized_phone(TranstechHelper.normalize_phone(consignment.consignee_phone, true))}" , otp: hashed_otp }
    respond_to do |format|
      format.xml { render :xml => apply_template(data.to_xml) }
      format.json { render json: data }
    end
  end

  def pickup_attempt
    from_lmd = params[:mobile_number].present? ? false : true
    if from_lmd
      consignment = @current_user.find_pickable_consignment_by_id(params[:id])
    else
      #only working for lmd right now.
    end
    validate_for_pickup(consignment, from_lmd)
    pickup_manifest = consignment.active_pickup_manifest
    if pickup_manifest.present? && pickup_manifest.is_out_for_pickup?
      unless pickup_manifest.record_pickup_attempt([consignment], consignment.consignor_address, current_user, false, {consignment.id => pickup_attempt_attrs(params[:lr])}, DateTime.now, false)
        raise APIError.new(message: "Unable to record pickup attempt", status: APIError::RecordInvalid, code: "API00011")
      end
    else
      unless consignment.record_pickup_attempt(current_user, pickup_attempt_attrs(params[:lr]))
        raise APIError.new(message: "Unable to record pickup attempt", status: APIError::RecordInvalid, code: "API00011")
      end
    end
    respond_to do |format|
      format.xml  { render xml: consignment.to_xml(only: [:id, :number], root: :lr) }
      format.json { render json: consignment.as_json(only: [:id, :number], root: :lr) }
    end
  end

  def deliveryAttempt
    from_lmd = params[:mobile_number].present? ? false : true
    skip_active_delivery_trip = params[:skip_active_delivery_trip].present? && params[:skip_active_delivery_trip] == "true" ? true : false
    if from_lmd
      consignment = @current_user.find_deliverable_consignment_by_id(params[:id])
    else
      consignment = get_driver_and_consignment_details(params[:mobile_number], params[:id].to_i)
    end
    validate_for_delivery(consignment, from_lmd, params[:lr], skip_active_delivery_trip)
    Lr.transaction do
      consignment.record_delivery(delivery_attempt_attrs(params[:lr])) if !consignment.delivered?
      reason_code = CategoryCode.find_by_name_and_category(params[:lr][:reason_code], "DeliveryExceptionCode") if params[:lr][:reason_code].present?
      manifest_lr = consignment.manifest_lrs.find_by_manifest_id(consignment.manifests.select(&:delivery?).last)
      manifest_lr.update_attributes!(delivery_attempted: true, delivery_attempt_reason_code_id: reason_code.try(:id)) if manifest_lr.present?
      consignment.update_delivery_slot!(params[:lr].slice(:appointment_slot_id, :appointment_slot_date)) if params[:lr][:appointment_slot_id].present? && params[:lr][:appointment_slot_date].present?
    end

    respond_to do |format|
      format.xml  { render xml: consignment.to_xml(only: [:id, :number], root: :lr) }
      format.json { render json: consignment.as_json(only: [:id, :number], root: :lr) }
    end
  end

  def attach
    consignment = nil
    from_lmd = params[:mobile_number].present? ? false : true
    if from_lmd
      consignment = get_consignment_for_attachment(params[:consignment_number], params[:delivery_number]) if (params['consignment_number'].present? || params['delivery_number'].present?)
      consignment = @current_user.find_deliverable_consignment_by_id(params[:id]) if consignment.blank? && params[:id].present?
      consignment = @current_user.find_deliverable_consignment_by_number(params[:consignment_number]) if consignment.blank? && params[:consignment_number].present?
    else
      consignment = get_driver_and_consignment_details(params[:mobile_number], params[:id].to_i, params[:consignment_number])
    end

    raise APIError.new(message: "Invalid consignment", status: APIError::RecordInvalid, code: "API00011") if consignment.blank?
    raise APIError.new(message: "Invalid attachment type", status: APIError::RecordInvalid, code: "API00014") unless Attachment.valid_type?(consignment, params[:attachment_type], current_user.try(:company_id), ignore_status_check=true)
    raise APIError.new(message: "Invalid file", status: APIError::RecordInvalid, code: "API00015") unless params[:file].present?
    
    consignment.add_attachement(params, current_user.try(:id))

    respond_to do |format|
      format.xml  { render xml: consignment.to_xml(only: [:id, :number], root: :lr) }
      format.json { render json: consignment.as_json(only: [:id, :number], root: :lr) }
    end
  end

  def list
    # Responds error if number of requested numbers are more than 25
    if params[:lr].present? && params[:lr][:number].kind_of?(Array) && params[:lr][:number].uniq.size > 25
      raise APIError.new(message: "Too many Numbers requested. Please request for less or equal to 25 Numbers", status: APIError::RecordInvalid, code: "API00052")
    end 

    if params[:lr].blank? || !params[:lr].to_h.is_a?(Hash) || params[:lr].reject{|k, v| v.blank? || k.to_s == "service_provider_id"}.blank?
      raise APIError.new(message: "Invalid input", status: APIError::RecordInvalid, code: "API00015")
    end
    company = get_service_provider(params).presence || current_company
    add_shipper_criteria(params)

    can_show_events = can_show_events_for_list(params)
    from_last_event_at, to_last_event_at = get_last_event_at_range(params[:lr])
    lrs = get_lrs_list(params, company, can_show_events)
    can_show_events, can_show_child_lrs, can_show_payments, can_show_consignment_invoice_for_list = can_show_events_for_list(params), can_show_child_lrs_for_list(params), can_show_payments(params), can_show_consignment_invoice_for_list(params)
    show_trip_details = show_trip_details?(params)

    if lrs.present?
      parent_attributes, children = get_template
      parent_attributes += [:reason_for_delay, :number_of_items_short, :number_of_items_damaged, :number_of_items_delivered]
      parent_attributes += [:delivery_order_numbers, :display_delivery_appointment_slot] if params[:lr].present? && params[:lr]['consignee-company-id'].present?
      parent_attributes -= [:current_eta, :original_eta, :invoice_number]

      respond_to do |format|
        format.xml  { render xml: lrs.to_xml(only: {}, methods: parent_attributes, include: children, procs: get_proc(from_last_event_at, to_last_event_at, can_show_events, can_show_child_lrs, show_trip_details, can_show_payments, true, can_show_consignment_invoice_for_list), root: 'lrs')}
        format.json { render json: get_json_for_list(lrs, parent_attributes, children, from_last_event_at, to_last_event_at, can_show_events, can_show_child_lrs, show_trip_details, can_show_payments, true, can_show_consignment_invoice_for_list) }
      end
    else
      respond_to do |format|
        format.xml  { render xml: {}.to_xml(root: 'lrs') }
        format.json { render json: {lrs: []}.as_json }
      end
    end
  end

  def get_service_provider(params)
    return nil if params[:lr].blank?

    service_provider_id = params[:lr]['service-provider-id'].presence || params[:lr][:service_provider_id].presence
    service_provider_id = service_provider_id.to_i if service_provider_id.present?

    service_provider_company_code = params[:lr]['service-provider-company-code'].presence || params[:lr][:service_provider_company_code].presence 

    return nil unless service_provider_company_code.present? || service_provider_id.present?
    return current_company if current_company.is_a?(ServiceProvider) && ((current_company_id == service_provider_id.to_i) || (current_company&.code&.present? && current_company&.code&.downcase == service_provider_company_code&.downcase))

    sp = current_company.vendor_companies_for(service_provider_id, service_provider_company_code, "").try(:last)
    raise APIError.new(message: "Unable to find Service Provider", status: APIError::RecordInvalid, code: "API00015") unless sp.present?
    sp
  end

  def add_shipper_criteria(params)
    return unless params[:lr].present? || current_company.blank?

    shipper_id = params[:lr]['shipper-id'].presence || params[:lr][:shipper_id].presence
    shipper_id = shipper_id.to_i if shipper_id.present?
    shipper_company_code = params[:lr]['shipper-company-code'].presence || params[:lr][:shipper_company_code].presence
    shipper_group        = params[:lr]['shipper-company-group'].presence || params[:lr][:shipper_company_group].presence
    return if shipper_id.blank? && shipper_company_code.blank? && shipper_group.blank?


    if current_company.is_a?(Shipper) &&
        ((shipper_id.present? && current_company_id == shipper_id) || 
         (shipper_company_code.present? && current_company.code.to_s.downcase == shipper_company_code.downcase))
      params[:lr][:shipper_id] = current_company.id
    end

    shipx_customer = current_company.shipx_customer
    company = (current_company.shipx_customer? || shipx_customer.primary_customer?(current_company)) ? current_company : shipx_customer

    if params[:lr][:shipper_id].blank? && (shipper_company_code.present? || shipper_id.present?)
      shipper = company.customer_companies_for(shipper_id, shipper_company_code, "")
      raise APIError.new(message: "Unable to find Shipper", status: APIError::RecordInvalid, code: "API00015") unless shipper.present?
      params[:lr][:shipper_id] = shipper.first.try(:id)
    end

    if params[:lr][:shipper_id].blank? && shipper_group.present?
      group_ids = CompanyGroup.where(name: shipper_group, holder_id: company.id, company_type: ['customer',nil,""]).pluck(:id).compact.uniq if shipper_group.present?
      shipper_ids = company.primary_customers.where(company_group_id: group_ids).pluck(:id).compact.uniq if group_ids.present?
      raise APIError.new(message: "Unable to find Shipper", status: APIError::RecordInvalid, code: "API00015") unless shipper_ids.present?
      params[:lr][:shipper_id] = shipper_ids
    end
  end

  def delivery_slots
    consignment = get_master_lr_by_id(params)
    _methods = [:number, :shipper_id, :shipper_name, :service_provider_id, :service_provider_name, :consignor_company_id,
                :consignor_company_name, :consignee_company_id, :consignee_company_name, :delivery_order_numbers, :ref1,
                :display_delivery_appointment_slot, :slots]
    if consignment.present?
      respond_to do |format|
        format.xml  { render :xml => consignment.to_xml(:only=>:id, :methods=> _methods, :root=>'lr') }
        format.json  { render :json => consignment.to_json(:only=>:id, :methods=> _methods, :root=>'lr') }
      end
    else
      raise ActiveRecord::RecordNotFound, "Couldn't find consignment with ID=#{params[:id]}"
    end
  end

  def delivery_update_slot
    consignment = get_master_lr_by_id(params)
    toe_attrs = {}
    toe_attrs["appointment_slot_id"] = params["lr"]["slot-id"] if params["lr"].present? &&  params["lr"]["slot-id"].present?
    toe_attrs["appointment_slot_date"] = params["lr"]["slot-date"] if params["lr"].present? &&  params["lr"]["slot-date"].present?
    e_attrs = {:notes => params["lr"].present? &&  params["lr"]["slot-notes"].present? ? params["lr"]["slot-notes"] : nil}

    if consignment.present? && consignment.validate_delivery_slot(toe_attrs) && consignment.update_delivery_slot!(toe_attrs, e_attrs)
      parent_attributes, children = get_template(events: true, charges: true, attachments: true)
      parent_attributes += [:delivery_order_numbers, :display_delivery_appointment_slot]
      xml_data = consignment.to_xml(:only=>{}, :methods=> parent_attributes, :include=> children, :root=>'lr')

      respond_to do |format|
        format.xml  { render :xml => xml_data}
        format.json  { render :json => Hash.from_xml(xml_data).to_json }
      end
    else
      raise ActiveRecord::RecordNotFound, "Unable to update slot with Consignment ID=#{params[:id]}"
    end
  end

  def positions
    consignment = get_consignment_by_id(params)
    if consignment.present?

      _proc = Proc.new do |op, rec|
        op[:builder].tag!('origin', rec.origin_coordinate.try(:latlng).to_a.join(', '))
        op[:builder].tag!('current', rec.current_position)
        op[:builder].tag!('destination', rec.destination_coordinate.try(:latlng).to_a.join(', '))
      end
      xml_data = consignment.to_xml(only: [:id, :number], procs: _proc, root: :lr)

      respond_to do |format|
        format.xml  { render xml: xml_data }
        format.json { render json: Hash.from_xml(xml_data).to_json }
      end
    else
      raise ActiveRecord::RecordNotFound, "Unable to fetch Position of Lr #{params[:id]}"
    end
  end

  def record_payment
    params[:payments], lr = get_payment_attrs(params[:payment])
    payment_id = lr.update_payments(params)
    payment = Payment.find(payment_id) if payment_id.present?
    if payment.present?
      respond_to do |format|
        format.xml  { render xml: payment.print_xml }
        format.json { render json: Hash.from_xml(payment.print_xml).to_json }
      end
    else
      Rails.logger.error(lr&.errors&.full_messages&.join(','))
      raise APIError.new(message: lr&.errors&.full_messages&.join(','), status: APIError::RecordInvalid, code: "API00006")
    end
  end

  def create_packages
    @lr = get_consignment_by_id(params[:lr]) if params[:lr].present?
    @lr = get_consignment_for_package(params[:lr]) if @lr.blank? && params[:lr].present? && params[:lr][:number].present?
    is_system_generated = params[:is_system_generated].present? ? params[:is_system_generated] : false
    if @lr.present? && generate_package_items_for(params[:lr][:packages], is_system_generated)
      xml_data = get_package_items_xml
      respond_to do |format|
        format.xml  { render xml: xml_data }
        format.json { render json: Hash.from_xml(xml_data).to_json }
      end
    else
      raise APIError.new(message: "Unable to Create Package Items", status: APIError::RecordInvalid, code: "API00006")
    end
  end

  def get_packages
    @lr = get_consignment_by_id(params)
    if @lr.present?
      if @lr.package_items.present? && @lr.package_items.size != @lr.number_of_packages
        raise APIError.new(message: "All the labels are not generated", status: APIError::RecordInvalid, code: "API00006")
      else
        @lr.generate_package_items if @lr.package_items.blank?
        xml_data = get_package_items_xml
        respond_to do |format|
          format.xml  { render xml: xml_data }
          format.json { render json: Hash.from_xml(xml_data).to_json }
        end
      end
    else
      raise APIError.new(message: "Unable to find Consignment", status: APIError::RecordInvalid, code: "API00006")
    end
  end

  def fetch_package_label
    raise APIError.new(message: "Package Label missing, Please enter a valid Package Label", status: APIError::RecordInvalid, code: "API00006") unless params[:package_label].present?
    package_label = params[:package_label]&.to_s 
    lr = Lr.fetch_by_package_label(package_label, current_user&.company_id, false)
    xml_data = get_package_details_for_lr_xml(lr,package_label, false) if lr.present?
    if xml_data.present?     
      respond_to do |format|
        format.xml  { render xml: xml_data }
        format.json { render json: Hash.from_xml(xml_data).to_json }
      end
    else
      raise APIError.new(message: "Unable to find Consignment for the scanned package label", status: APIError::RecordInvalid, code: "API00006")
    end  
  end

  def fetch_packages_for_lr
    raise APIError.new(message: "Lr No. missing, Please enter a valid LR Number", status: APIError::RecordInvalid, code: "API00006") unless params[:lrNumber].present?
    lrNumber = params[:lrNumber]&.to_s if params[:lrNumber].present?
    lr = Lr.where(number: lrNumber).where("shipper_id = ? OR service_provider_id = ? OR consignor_company_id = ? OR consignee_company_id = ?",
                                     current_company_id, current_company_id, current_company_id, current_company_id).where("state NOT IN (?)", TransportOrder::CLOSED_STATUSES).last if lrNumber.present?
    lr = lr.present? && lr.outsourced_lr.present? ? lr&.outsourced_lr : lr
    xml_data = get_package_details_for_lr_xml(lr,nil, true) if lr.present?
    if xml_data.present?     
      respond_to do |format|
        format.xml  { render xml: xml_data }
        format.json { render json: Hash.from_xml(xml_data).to_json }
      end
    else
      raise APIError.new(message: "Unable to find Consignment for the scanned number/label", status: APIError::RecordInvalid, code: "API00006")
    end 
  end

  def tracking_hash_url(lr)
    URI.join(request.url, '/tracking?th=' + lr.tracking_hash).to_s
  end

  def cancel
    attrs = params[:lr].presence || params[:consignment].presence || {}
    consignment = get_consignment_by_id(attrs) if attrs.present?
    consignment = get_consignment_for_package(attrs) if consignment.blank? && attrs[:number].present?
    raise APIError.new(message: "Unable to find Consignment", status: APIError::RecordInvalid, code: "API00001") if consignment.blank?

    if ConsignmentImportHelper.cancel_consignment(consignment, attrs, current_user)
      respond_to do |format|
        format.xml { render xml: consignment.to_xml(only: [:id], :methods => [:number, :status, :invoice_number] , root: 'consignment') }
        format.json { render json: consignment.to_json(only: [:id], :methods => [:number, :status, :invoice_number] , root: 'consignment') }
      end
    else
      raise APIError.new(message: "Unable to Cancel Consignment", status: APIError::RecordInvalid, code: "API00001")
    end
  end

  def cancel_get_consignment_for_package(params)
    current_company = current_user.try(:company)
    params['shipper_company_code'] = (params['shipper_company_code'].presence || params['shipper_code'])
    params['service_provider_company_code'] = (params['service_provider_company_code'].presence || params['service_provider_code'])
    return nil if params[:number].blank? || current_company.blank?
    if current_company.is_a?(Shipper)
      shipper         = current_company
      current_company = ConsignmentImportHelper.get_service_provider_company(params, shipper)
    else
      shipper = ConsignmentImportHelper.get_shipper_company(params, current_company)
    end
    service_provider = ConsignmentImportHelper.get_service_provider_company(params, shipper, current_company)
    service_provider = current_company if service_provider.blank? && current_company.is_a?(ServiceProvider)
    return nil if service_provider.blank?
    lrs = service_provider.lrs.where(number: params[:number])
    lrs = lrs.select{|lr| lr.original_shipper.try(:id) == shipper.try(:id)} if shipper.present?
    return lrs.size == 1 ? lrs.last : nil
  end

  private 

  def scan_and_deliver_response_xml(consignment, version)
    return unless consignment.present?
    consignment.to_xml(consignment_details_params(version))
  end

  def scan_and_deliver_response_json(consignment, version)
    return unless consignment.present?
    _str_json = Hash.from_xml(scan_and_deliver_response_xml(consignment, version)).to_json
    JSON.parse(_str_json,:symbolize_names => true)
  end

  def consignment_details_params(version=nil)
    lr_content_proc = Proc.new do |op, rec|
      to_uom = rec&.lr&.lr_content_first_line_uom 
      op[:builder].tag!(:length, rec.convert_length_to_new_uom(to_uom))
      op[:builder].tag!(:width, rec.convert_width_to_new_uom(to_uom))
      op[:builder].tag!(:height, rec.convert_height_to_new_uom(to_uom))
      op[:builder].tag!(:uom, to_uom) 
      op[:builder].tag!(:id, rec.id)
      op[:builder].tag!(:product_id, rec.product_id)
      op[:builder].tag!(:units, rec.units)
      op[:builder].tag!(:unit_type, rec.unit_type)
      op[:builder].tag!(:product_name, rec.product_name)
    end
    package_item_fields = [:id, :label, :lr_content_id, :product_id]
    lr_contents_fields = [:id, :product_id, :units, :unit_type, :uom, :length, :width, :height, :product_name]
    lr_methods = [:number, :consignor_company_name, :shipper_name, :consignee_company_name, :consignee_name, 
                   :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :original_eta,
                   :number_of_packages, :cod_amount, :balance_to_pay_amount, :balance_prepaid_amount,  :consignee_lat,
                   :consignee_lng, :temperature_required, :invoice_number, :ref1]
    if version == "2"
      lr_methods += [:shipper_name_with_code]
      lr_methods += [:otp_mandatory, :signature_mandatory, :consignment_type]
      lr_methods += [:consignor_name, :consignor_address_line1, :consignor_address_line2,
                     :consignor_city, :consignor_state, :consignor_pin, :consignor_phone,
                     :consignor_facility_code, :consignor_address_id, :consignor_lat, :consignor_lng]
      lr_methods += [:consignee_facility_code, :consignee_address_id]
      lr_methods += [:provided_service_option_id, :provided_service_name, :state, :weight, :weight_measure, :credit_ledger_name, :billed_weight_in_kgs]
      lr_methods += [:pickup_branch_code, :pickup_branch_facility_name, :serving_facility_code, :serving_facility_name]
      lr_methods += [:balance_customer_amount_in_process, :consignment_value_in_float, :chargable_weight, :total_charges]
      lr_methods += [:confirmation_status, :created_at_in_24hr_format]
      lr_methods += [:risk_at, :shipper_driver_app_print_template]
    end

    lr_proc = Proc.new do |op, rec|
      op[:builder].tag!(:primary_lr_id, rec.primary_lr_value_of(:id))
      op[:builder].tag!(:delivery_by_package_scan, rec.delivery_by_package_scan? ? "Y" : "N")
      if version == "2"
        rec.special_service_names.to_xml(builder: op[:builder], skip_instruct: true, methods: [:to_s], root: 'special_services')
        sec_to_r_d_l_m = rec.sec_tro_or_last_delivery_lane_manifest
        op[:builder].tag!(:vehicle_number, sec_to_r_d_l_m.try(:vehicle).try(:registration_number))
        op[:builder].tag!(:delivery_trip_number, rec&.last_delivery_lane_manifest.try(:number).presence || sec_to_r_d_l_m.try(:number))
        op[:builder].tag!(:otp, rec.last_active_manifest_lr&.hashed_otp)
        op[:builder].tag!(:manifest_lr_status, rec.last_active_manifest_lr&.status)
        op[:builder].tag!(:eway_process_required, rec.eway_process_required?)
        #op[:builder].tag!(:draft_lr_uom, rec.lr_content_first_line_uom ) if rec.is_draft?
        op[:builder].tag!(:pickup_branch_city, rec.pickup_branch&.city)
        op[:builder].tag!(:serving_facility_city, rec.serving_facility_at_destination&.city)
        op[:builder].tag!(:payment_mode, rec&.payment_mode)
        op[:builder].tag!(:created_at, TranstechHelper.notify_date_24hr_Clock(rec&.created_at))
        op[:builder].tag!(:purpose, rec.last_active_manifest.present? ? rec.last_active_manifest_lr&.purpose.presence || ManifestLr::PURPOSE_FLAG_DELIVERY : nil ) # We are considering blank as delivery for now. Bad.
        #op[:builder].tag!(:consignee_pin_region_name, rec.consignee_pin_region_name(current_company_id))
        op[:builder].tag!(:can_deliver_to_pay_without_payment, @current_user.can_deliver_to_pay_without_payment?(rec) )
        op[:builder].tag!(:pod_verification_tries, rec&.pod_verification_attempts)
        rec&.reference_type1_list(false).to_xml(builder: op[:builder], root: :reference_type1_list, skip_instruct: true, indent: 0)
        rec&.reference_type2_list(false).to_xml(builder: op[:builder], root: :reference_type2_list, skip_instruct: true, indent: 0)
        rec.active_slots.to_xml(builder: op[:builder], root: :delivery_slots, skip_instruct: true, indent: 0) if [ManifestLr::PURPOSE_FLAG_DELIVERY, ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY, nil].include?(rec.last_active_manifest_lr&.purpose)
        
        (rec.delivery_mandatory_documents).to_xml(builder: op[:builder],  skip_instruct: true, indent: 0, root: :mandatory_documents )
        (rec.delivery_optional_documents).to_xml(builder: op[:builder], skip_instruct: true, indent: 0, root: :optional_documents)
        if rec.is_draft? && rec.display_lr_contents&.size > 1
          rec&.display_lr_contents&.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs: [lr_content_proc],root: 'lr_contents')
        else
          rec&.display_lr_contents&.to_xml(builder: op[:builder], skip_instruct: true, only: lr_contents_fields, root: 'lr_contents')
        end
      end
      rec.display_package_items.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:label, :product_name, :lr_content_id, :is_delivered, :is_damaged], root: 'labels')
      rec&.display_package_items&.to_xml(builder: op[:builder], skip_instruct: true, only: package_item_fields, root: 'package_items')
    end
    consignment_invoices_fields = [:id, :invoice_date, :invoice_number, :invoice_value, :cod_amount]
    consignment_invoices_fields += [:eway_bill_number, :eway_bill_expiry_date, :eway_bill_status] if version == "2"

    retVal =  { only: [:id], methods: lr_methods, procs: lr_proc }
    retVal[:include] = { consignment_invoice: { only: consignment_invoices_fields } } if version == "2"
    retVal
  end

  

  def detail_response_xml(consignment)
    return unless consignment.present?
    parent_attributes, children = get_template(events: true, charges: true, attachments: true)
    parent_attributes += [:delivery_order_numbers, :display_delivery_appointment_slot]
    parent_attributes -= [:current_eta, :original_eta, :invoice_number]
    _ci_proc = Proc.new do |op, rec|
      (rec.additional_ref&.data.presence || {} ).to_xml(builder: op[:builder], skip_instruct: true, only:{}, root: 'additional_refs')
    end
    _proc = Proc.new do |op, rec|
      sec_to_r_d_l_m = rec.sec_tro_or_last_delivery_lane_manifest
      op[:builder].tag!('primary_lr_id', rec.primary_lr_value_of(:id))
      op[:builder].tag!('vehicle-number', sec_to_r_d_l_m.try(:vehicle).try(:registration_number))
      op[:builder].tag!('driver-name', sec_to_r_d_l_m.try(:driver_name))
      op[:builder].tag!('driver-number',sec_to_r_d_l_m.try(:driver_mobile_number))
      op[:builder].tag!('display-eta', rec.show_revised_eta? ? (TranstechHelper.notify_date(rec.actual_current_eta).presence || "") : (TranstechHelper.notify_date(rec.actual_original_eta).presence || ""))
      op[:builder].tag!('original-eta', rec.publish_original_eta)
      op[:builder].tag!('current-eta', rec.publish_current_eta)
      op[:builder].tag!('invoice-number', rec.print_invoice_number)
      op[:builder].tag!('can_be_delivered', rec&.can_be_delivered?)
      op[:builder].tag!('outsourced_lr_id', rec.outsourced_lr.try(:id))
      op[:builder].tag!('outsourced_lr_can_be_delivered', rec.outsourced_lr.try(:can_be_delivered?))
      op[:builder].tag!('delivery_feedback_required', rec.master_lr.try(:delivery_feedback_required?) && !rec.master_lr.try(:delivery_feedback_recorded?))
      op[:builder].tag!('display_delivery_date', TranstechHelper.notify_date(rec.delivered_at)) if rec.delivered_at.present?
      op[:builder].tag!('consignee_pin_region_name', rec.consignee_pin_region_name(current_company_id))
      op[:builder].tag!('can_deliver_to_pay_without_payment', @current_user.can_deliver_to_pay_without_payment?(rec) )
      op[:builder].tag!('pod_verification_tries', rec&.pod_verification_attempts) 
      rec.child_lrs.to_xml(builder: op[:builder], skip_instruct: true, only: {}, :methods=> parent_attributes, :include=> children, :root=>'child-lrs') if rec.child_lrs.present?
      rec.contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: PRODUCT_METHODS , root: 'products')
      rec.master_lr.consignment_invoice.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs: _ci_proc, methods: CI_METHODS, root: 'consignment_invoices')
      (rec.additional_ref&.data.presence || {} ).to_xml(builder: op[:builder], skip_instruct: true, only:{}, root: 'additional_refs')
    end
    consignment.to_xml(:only=>{}, :methods=> parent_attributes, procs: _proc, :include=> children, :root=>'lr')
  end

  def detail_response_json(consignment)
    return unless consignment.present?
    _str_json = Hash.from_xml(detail_response_xml(consignment)).to_json
    JSON.parse(_str_json,:symbolize_names => true)
  end

  def pickup_response_xml(lr, from_lmd)
    return  unless lr.present?
    if from_lmd #consignment picked up from driver app, send back the following data for ack slip prints
      lr_methods = [:created_at_in_24hr_format, :consignor_company_name, :shipper_name, :consignee_company_name, :consignee_name,
             :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state,
             :consignee_pin, :consignee_phone, :number_of_packages, :cod_amount, :payment_mode,
             :invoice_number, :total_charges, :consignment_value_in_float, :chargable_weight,
             :consignment_type, :consignor_name, :consignor_address_line1,
             :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone,
             :consignor_facility_code, :consignee_facility_code, :consignor_address_id, :consignee_address_id,
             :weight, :weight_measure, :pickup_branch_code, :pickup_branch_facility_name,
             :serving_facility_code, :serving_facility_name, :confirmation_status,
             :balance_prepaid_amount, :balance_to_pay_amount, :risk_at, :shipper_driver_app_print_template]
      lr_proc = Proc.new do |op, rec|
        rec.special_service_names.to_xml(builder: op[:builder], skip_instruct: true, methods: [:to_s], root: 'special_services')
      end
    else
      lr_methods = lr_proc = []
    end
    consignment_invoices_fields = [:id, :invoice_date, :invoice_number, :invoice_value, :cod_amount]
    consignment_invoices_fields += [:eway_bill_number, :eway_bill_expiry_date, :eway_bill_status]

    lr.to_xml(only: [:id, :number], methods: lr_methods, procs: lr_proc, root: :lr, include: {consignment_invoice: { only: consignment_invoices_fields } } )
  end

  def pickup_response_json(lr, from_lmd)
    return unless lr.present?
    _str_json = Hash.from_xml(pickup_response_xml(lr, from_lmd)).to_json
    JSON.parse(_str_json,:symbolize_names => true)
  end

  def get_consignment_by_id(params)
    return nil if params[:id].blank?
    Lr.where(id: params[:id]).where("shipper_id = ? OR service_provider_id = ? OR consignor_company_id = ? OR consignee_company_id = ?",
                                     current_company_id, current_company_id, current_company_id, current_company_id).last
  end

  def get_consignment_by_number(params)
    return nil if params[:number].blank?
    lrs = Lr.where(number: params[:number]).where("shipper_id = ? OR service_provider_id = ? OR consignor_company_id = ? OR consignee_company_id = ?",
                                     current_company_id, current_company_id, current_company_id, current_company_id)
    lrs.detect{|lr| lr.service_provider_id == current_company_id}.presence || lrs.last
  end

  def get_consignment_type(type=nil, current_company)
    return nil if type.blank?
    types = CategoryCode.where(:category=> 'ConsignmentType', :company_id=> [current_company.id, nil])
    types = types.select{|a| a.name.match(Regexp.new(Regexp.escape(type.to_s), true))}
    types.size == 1 ? types.first.name : nil
  end

  def get_consignment_for_package(params)
    current_company = current_user.try(:company)
    params['shipper_company_code'] = (params['shipper_company_code'].presence || params['shipper_code'])
    params['service_provider_company_code'] = (params['service_provider_company_code'].presence || params['service_provider_code'])
    return nil if params[:number].blank? || current_company.blank?
    if current_company.is_a?(Shipper)
      shipper         = current_company
      current_company = ConsignmentImportHelper.get_service_provider_company(params, shipper)
    else
      shipper = ConsignmentImportHelper.get_shipper_company(params, current_company)
    end
    service_provider = ConsignmentImportHelper.get_service_provider_company(params, shipper, current_company)
    service_provider = current_company if service_provider.blank? && current_company.is_a?(ServiceProvider)
    return nil if service_provider.blank?
    lrs = service_provider.lrs.where(number: params[:number])
    lrs = lrs.select{|lr| lr.original_shipper.try(:id) == shipper.try(:id)} if shipper.present?
    return lrs.size == 1 ? lrs.last : nil
  end

  def get_master_lr_by_id(params)
    get_consignment_by_id(params).try(:master_lr)
  end

  def get_last_event_at_range(lr_params)
    return if lr_params.blank?
    from_time = convert_value(lr_params[:from_last_event_at].presence || "", :datetime)
    to_time = convert_value(lr_params[:to_last_event_at].presence || "", :datetime)

    # Quick fix to avoid the API being called with large range for last-event-at
    # TODO: Enhance the fix for lt/gt etc.
    # TODO: Method is confusing since it does both event list restriction and lr criteria check
    from_time = 1.year.ago if from_time.blank? && to_time.present?
    to_time = Time.current if to_time.blank? && from_time.present?
    raise APIError.new(message: "Last event at range cannot be more than 5 days", status: APIError::RecordInvalid, code: "API00011") if from_time.present? && to_time.present? && (to_time - from_time) > 5.days

    return if lr_params[:only_events_in_range].blank? || lr_params[:only_events_in_range].to_s.upcase != "Y"
    [from_time, to_time]
  end

  EVENT_ATTRIBUTES = [:event_type, :description, :event_location_display_name, :occurred_at, :recorded_at, :lat, :lng]
  CHARGE_LINE_ITEM_METHODS = [:description, :total_charge, :unit_charge, :units, :unit_measure, :estimated_units]
  PAYMENT_METHODS  = [:payment_date, :payment_type, :amount, :payment_mode, :ref1, :ref1_name, :ref2, :ref2_name]
  PRODUCT_METHODS  = [:product_name, :product_description, :inventory_reference_number, :units, :unit_type, :product_category_name, :delivery_order_number, :length, :width, :height, :uom]
  CI_METHODS = [:invoice_number, :pickable_units, :display_invoice_date, :invoice_value, :delivery_order_number, :eway_bill_number, :display_eway_bill_expiry_date, :eway_bill_status, :cod_amount]

  def get_template(options={})
    parent_attributes =  [:number, :id, :readable_status, :is_full_load, :request_id, :provided_service_name, :service_provider_id, :ref1, :ref2, :service_code, :delivery_vehicle_number, :tracking_hash]
    parent_attributes += [:original_shipper_name, :original_shipper_code, :shipper_name, :shipper_code]
    parent_attributes += [:consignor_company_id, :consignor_company_name]
    parent_attributes += [:consignor_address_id, :consignor_facility_name, :consignor_facility_code, :consignor_address_line1, :consignor_address_line2]
    parent_attributes += [:consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :origin_facility_category_name]
    parent_attributes += [:consignee_company_id, :consignee_company_name]
    parent_attributes += [:consignee_address_id, :consignee_facility_name, :consignee_facility_code, :consignee_address_line1, :consignee_address_line2,]
    parent_attributes += [:consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :destination_facility_category_name]
    parent_attributes += [:payment_mode, :consignment_value, :total_charge]
    parent_attributes += [:weight, :weight_measure, :volume, :volume_measure, :chargable_weight, :number_of_items]
    parent_attributes += [:delivered_at, :delivered_at_location, :delivered_to_contact_name, :last_event_at, :invoice_number]
    parent_attributes += [:dispatch_date, :original_eta, :ready_for_pickup_at, :tracking_status, :current_eta, :created_at]
    parent_attributes += [:dispatch_hold_status, :dispatch_hold_release_date]
    parent_attributes += [:balance_to_pay_amount, :cod_amount, :cod_payment_details]
    parent_attributes += [:delivery_ref1, :delivery_ref2, :delivery_ref1_type, :delivery_ref2_type, :delivery_verification_code]
    parent_attributes += [:pickup_branch_code, :delivery_branch_code]
    parent_attributes += [:pickup_branch_facility_name, :delivery_branch_facility_name]
    parent_attributes += [:truck_category_name, :procured_truck_category_name]
    parent_attributes += [:risk_at, :shipper_driver_app_print_template]
    parent_attributes += [:notes, :pickup_notes, :delivery_notes]

    children = Hash.new.tap do |h|
                 if options.present? 
                   h[:charge_line_items] = { only: {}, methods: CHARGE_LINE_ITEM_METHODS } if options[:charge].present?
                   h[:payments] = { only: {}, methods: PAYMENT_METHODS } if options[:payments].present?
                   h[:attachments] = { only: {}, methods: [:document_file_name, :document_type] } if options[:attachments].present?
                   h[:events] = { only: {}, methods: EVENT_ATTRIBUTES } if options[:events].present?
                   h[:consignment_invoices] = { only: {}, methods: CI_METHODS } if options[:consignment_invoices].present?
                 end
               end

    return [parent_attributes, children]
  end

  def get_lrs_list(params, company=nil, can_show_events=true)
    return [] if params.blank?
    company = current_user.company if company.blank?
    identifier = params[:lr].present? && params[:lr][:number].presence || nil
    if identifier.present?
      identifier = [identifier].flatten.compact.map(&:to_s)
      lrs = ["yes", "y"].include?(params[:lr]['include_canceled_lrs']&.downcase) ? Lr.where(number:identifier).compact.map(&:master_lr).compact : Lr.where(number:identifier).where('state != ?', Lr::CANCELED).compact.map(&:master_lr).compact
      lrs = lrs.select{ |lr| lr.present?  && lr.service_provider_id == company.id && [lr.shipper_id, lr.service_provider_id, lr.consignor_company_id, lr.consignee_company_id].compact.include?(current_company_id)}.compact
      consignee_company_id = params[:lr]['consignee-company-id'].presence || params[:lr][:consignee_company_id].presence
      lrs = lrs.select{ |lr| lr.consignee_company_id.to_s == consignee_company_id.to_s } if consignee_company_id.present?
      consignee_address_id = params[:lr]['consignee-address-id'].presence || params[:lr][:consignee_address_id].presence
      lrs = lrs.select{ |lr| lr.consignee_address_id&.to_s == consignee_address_id&.to_s } if consignee_address_id.present?
      consignor_address_id = params[:lr]['consignor-address-id'].presence || params[:lr][:consignor_address_id].presence
      lrs = lrs.select{ |lr| lr.consignor_address_id&.to_s == consignor_address_id&.to_s } if consignor_address_id.present?
      lrs.compact
    else
      query = ["yes", "y"].include?(params[:lr]['include_canceled_lrs']&.downcase) ? company.lrs : company.lrs.uncanceled
      query = query.where("shipper_id = ? OR consignor_company_id = ? OR consignee_company_id = ?",
                                     current_company_id, current_company_id, current_company_id) if company.id != current_company_id
      # query = query.where('id > ?', params[:last_id].to_i) if params[:last_id].present?
      query = query.where('transport_orders.id > ?', params[:last_id].to_i) if params[:last_id].present?

      query = add_criteria_filter(Lr, params[:lr].reject{|k,v| ["invoice_number", "invoice-number"].include?(k)}, query) if params[:lr].present?
      query = get_inner_criteria_for(query, params[:lr]) if params[:lr].present?
      query = query.order('transport_orders.id ASC')
      lr_includes = [:provided_service, :events, :consignor_address, :consignee_address, :serving_facility_at_origin, :serving_facility_at_destination]
      lr_includes += [:events] if can_show_events
      secondary_children = can_show_events ? [:provided_service, :events] : [:provided_service]
      lr_includes += [{ secondary_transport_orders: secondary_children }]

      if params[:page].present? && params[:page].to_i > 0
        query = query.includes(lr_includes)
        lrs = query.paginate(page: params[:page].to_i, per_page: INTEGRATION_MAX_RECORDS).all
      else
        lr_ids = query.select(:id).map(&:id).first(100)
        lrs = Lr.where(id: lr_ids).order('id ASC').includes(lr_includes).all
      end
      lrs
    end
  end

  def get_inner_criteria_for(query, params)
    do_number = params[:delivery_order_number].presence || params['delivery-order-number'].presence || nil
    invoice_number = params[:invoice_number].presence || params['invoice-number'] || nil
    eway_bill_number = params[:eway_bill_number].presence || params['eway-bill-number'] || nil
    inventory_reference = params[:inventory_reference].presence || params['inventory-reference'] || nil
    draft = params[:draft]
    if do_number.present? || invoice_number.present? || eway_bill_number.present?
      ci_lr_ids = ConsignmentInvoice.select('lr_id')
      ci_lr_ids = ci_lr_ids.where(delivery_order_number: do_number) if do_number.present?
      ci_lr_ids = ci_lr_ids.where(invoice_number: invoice_number) if invoice_number.present?
      ci_lr_ids = ci_lr_ids.where(eway_bill_number: eway_bill_number) if eway_bill_number.present?
      ci_lr_ids = ci_lr_ids.map(&:lr_id)
      if ci_lr_ids.present?
         query = query.where(id: ci_lr_ids)
      elsif invoice_number.present?
	      query = query.where(invoice_number: invoice_number)
      end
    end
    if inventory_reference.present?
      lc_ids = LrContent.select('lr_id').where(inventory_reference: inventory_reference).map(&:lr_id)
      query = query.where(id: lc_ids) if lc_ids.present?
    end
    if ["true", "y"].include?(draft.to_s.downcase)
      query = query.eager_load(:transport_order_extension).where('transport_order_extensions.draft = ?', true)
    elsif ["false", "n"].include?(draft.to_s.downcase)
      query = query.eager_load(:transport_order_extension).where('transport_order_extensions.draft = ?', false) 
    end
    query
  end

  def get_proc(from_time, to_time, can_show_events=true, can_show_child_lrs=false, show_trip_details=false, can_show_payments=false, can_show_additional_ref=true, can_show_consignment_invoice_for_list=false)
    Proc.new do |op, rec|

      op[:builder].tag!('display-eta', rec.show_revised_eta? ? (TranstechHelper.notify_date(rec.actual_current_eta).presence || "") : (TranstechHelper.notify_date(rec.actual_original_eta).presence || ""))
      op[:builder].tag!('original-eta', rec.publish_original_eta)
      op[:builder].tag!('current-eta', rec.publish_current_eta)
      op[:builder].tag!('invoice-number', rec.print_invoice_number)
      op[:builder].tag!('tracking-hash-url', tracking_hash_url(rec))
      op[:builder].tag!('display-delivery-date', TranstechHelper.notify_date(rec&.delivered_at)) if rec.delivered_at.present?
      if can_show_child_lrs.present?
        child_lrs = [rec, rec.outsourced_lr].uniq.compact.reject{|l| !l.respond_to?(:child_lrs)}.map(&:child_lrs).flatten
        child_lrs.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:id, :number, :tracking_status], root: 'child-lrs')
      end
      user = current_user.try(:subscribed_event_types).present? ? current_user : nil
      if can_show_consignment_invoice_for_list
        _ci_proc = Proc.new do |op, rec|
          (rec.additional_ref&.data.presence || {} ).to_xml(builder: op[:builder], skip_instruct: true, only:{}, root: 'additional_refs') if can_show_additional_ref
        end
        rec.master_lr.consignment_invoice.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs: _ci_proc, methods: CI_METHODS, root: 'consignment_invoice')
      end
      (can_show_events ? rec.all_events(user, false, from_time, to_time) : []).to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: EVENT_ATTRIBUTES, root: 'events')
      (can_show_payments ? rec.payments : []).to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: PAYMENT_METHODS, root: 'payments')
      _lc_proc = Proc.new do |op, rec|
        (rec.additional_ref&.data.presence || {} ).to_xml(builder: op[:builder], skip_instruct: true, only:{}, root: 'additional_refs') if can_show_additional_ref
      end
      rec.lr_contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs: _lc_proc, methods: PRODUCT_METHODS , root: 'products')
      if show_trip_details && rec.respond_to?(:manifests)
        rec.manifests.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:id, :number, :vendor_name, :vendor_code, :driver_name, :driver_mobile_number, :status], root: :trips)
      end
      (rec.additional_ref&.data.presence || {} ).to_xml(builder: op[:builder], skip_instruct: true, only:{}, root: 'additional_refs') if can_show_additional_ref
    end
  end

  def get_json_for_list(lrs, parent_attributes, children, from_time=nil, to_time=nil, can_show_events=true, can_show_child_lrs=false, show_trip_details=false, can_show_payments=false, can_show_additional_ref=true, can_show_consignment_invoice_for_list=false)
    Hash.new.tap do |hash|
      hash[:lrs] = lrs.map do |lr|
        lr_hash = lr.as_json(only: {}, methods: parent_attributes, include: children, root: :lr)
        lr_hash[:lr][:display_eta] = lr.show_revised_eta? ? (TranstechHelper.notify_date(lr.actual_current_eta).presence || "") : (TranstechHelper.notify_date(lr.actual_original_eta).presence || "")
        lr_hash[:lr][:original_eta] = lr&.publish_original_eta
        lr_hash[:lr][:current_eta] = lr&.publish_current_eta
        lr_hash[:lr][:invoice_number] = lr&.print_invoice_number
        lr_hash[:lr][:tracking_hash] = lr&.tracking_hash
        lr_hash[:lr][:display_delivery_date] = TranstechHelper.notify_date(lr.delivered_at) if lr.delivered_at.present?
        if can_show_child_lrs.present?
          child_lrs = [lr, lr.outsourced_lr].uniq.compact.map(&:child_lrs).flatten
          lr_hash[:child_lrs] = child_lrs.as_json(only: {}, methods: [:id, :number, :tracking_status], root: 'child-lrs')
        end
        lr_hash[:lr][:tracking_hash_url] = tracking_hash_url(lr)
        if can_show_consignment_invoice_for_list
          lr_hash[:consignment_invoices] = lr.master_lr.consignment_invoice.map do |ci|
            ci_hash = ci.as_json(only: {}, methods: CI_METHODS, root: :consignment_invoice)
            ci_hash[:consignment_invoice][:additional_refs] = ci&.additional_ref&.data.presence || {} if can_show_additional_ref
            ci_hash
          end
        end
        lr_hash[:events] = lr.all_events(current_user, false, from_time, to_time).as_json(only: {}, methods:EVENT_ATTRIBUTES, root: 'event') if can_show_events
        lr_hash[:payments] = lr.payments.as_json(only: {}, methods:PAYMENT_METHODS, root: 'payments') if can_show_payments
        # lr_hash[:products] = lr.contents.as_json(only: {}, methods:PRODUCT_METHODS, root: 'products')
        lr_hash[:products] = lr.master_lr.contents.map do |lc|
          lc_hash = lc.as_json(only: {}, methods: PRODUCT_METHODS, root: :product)
          lc_hash[:product][:additional_refs] = lc&.additional_ref&.data.presence || {} if can_show_additional_ref
          lc_hash
        end
        if show_trip_details && lr.respond_to?(:manifests)
          lr_hash[:trips] = lr.manifests.as_json(only: {}, methods: [:id, :number, :vendor_name, :vendor_code, :driver_name, :driver_mobile_number, :status], root: 'trip')
        end
        lr_hash[:additional_refs] = lr.additional_ref&.data.presence || {} if can_show_additional_ref
        lr_hash
      end
    end
  end

  def can_show_events_for_list(attrs=nil)
    return false if attrs.present? && attrs[:lr].present? && attrs[:lr]['skip-events'].present? && attrs[:lr]['skip-events'].to_s.strip.downcase == "y"
    true
  end

  def show_trip_details?(attrs=nil)
    attrs.present? && attrs[:lr].present? && attrs[:lr][:show_trip_details].present? && attrs[:lr][:show_trip_details].to_s.strip.downcase == "y"
  end

  def can_show_child_lrs_for_list(attrs=nil)
    return true if attrs.present? && attrs[:lr].present? && attrs[:lr][:show_child_lrs].present? && attrs[:lr][:show_child_lrs].to_s.strip.downcase == "y"
    false
  end

  def can_show_payments(attrs=nil)
    return true if attrs.present? && attrs[:lr].present? && attrs[:lr][:show_payments].present? && attrs[:lr][:show_payments].to_s.strip.downcase == "y"
    false
  end

  def can_show_consignment_invoice_for_list(attrs=nil)
    return true if attrs.present? && attrs[:lr].present? && attrs[:lr][:show_consignment_invoice].present? && attrs[:lr][:show_consignment_invoice].to_s.strip.downcase == "y"
    false
  end

  def get_json_for_track(lr, lr_methods)
    json = lr.as_json(only: [:id], methods: lr_methods, root: :lr)
    json[:lr][:dispatch_date] = TranstechHelper.notify_date(lr.dispatch_date)
    json[:lr][:pickup_expected_at] = TranstechHelper.notify_date(lr.pickup_expected_at)
    json[:lr][:dispatch_hold_release_date] = TranstechHelper.notify_date(lr.dispatch_hold_release_date)
    json[:lr][:display_eta] = lr.show_revised_eta? ? (TranstechHelper.notify_date(lr.actual_current_eta).presence || "") : (TranstechHelper.notify_date(lr.actual_original_eta).presence || "")
    json
  end

  def reference_type_is_valid?(ref1_type, ref2_type, consignment)
    flag = true
    return true unless ref1_type.present? || ref2_type.present?
    flag = consignment.reference_type1_list.flatten.uniq.include?(ref1_type) if ref1_type.present?
    flag = flag && consignment.reference_type2_list.flatten.uniq.include?(ref2_type) if ref2_type.present?
    return flag
  end

  def is_valid_reference?(ref1, ref1_type, ref2, ref2_type)
    flag = true
    return true unless ref1.present? || ref1_type.present? || ref2.present? || ref2_type.present?
    flag = false if (ref1.present? && ref1_type.blank?) || (ref2.present? && ref2_type.blank?) || (ref1.blank? && ref1_type.present?) || (ref2.blank? && ref2_type.present?)
    return flag
  end

  def validate_delivery_ref(attrs, consignment)
    raise APIError.new(message: "Invalid Reference type", status: APIError::RecordInvalid, code: "API00011") unless reference_type_is_valid?(attrs[:delivery_ref1_type], params[:delivery_ref2_type], consignment)
    raise APIError.new(message: "Incomplete Reference details. Either Reference type and value should be present or both should be empty", status: APIError::RecordInvalid, code: "API00011") unless is_valid_reference?(attrs[:delivery_ref1], attrs[:delivery_ref1_type], attrs[:delivery_ref2], attrs[:delivery_ref2_type])
  end

  def validate_for_pickup(consignment, from_lmd=true)
    raise APIError.new(message: "Invalid consignment", status: APIError::RecordInvalid, code: "API00011") if consignment.blank?
    ### More validation will be added
  end

  def validate_for_delivery(consignment, from_lmd=true, attrs={}, skip_active_delivery_trip = false)
    raise APIError.new(message: "Invalid consignment", status: APIError::RecordInvalid, code: "API00011") if consignment.blank?
    if !consignment.delivered?
      validate_delivery_ref(params[:lr], consignment)
      #raise APIError.new(message: "Consignment already delivered", status: APIError::RecordInvalid, code: "API00013") if consignment.delivered?
      raise APIError.new(message: "Delivery cannot be recorded for consignment", status: APIError::RecordInvalid, code: "API00014") unless consignment.can_be_delivered?
      return if attrs.present? && attrs[:delivered_through].to_s.downcase == "consigneeapp" #consignee not have delivery_user_id so skipping
      return if skip_active_delivery_trip
      if from_lmd && !consignment.skip_active_delivery_trip? && !(current_company.is_a?(ServiceProvider) && !current_company.shipx_customer?)
        manifest = consignment.manifests.where(status: Manifest::ACTIVE).where(delivery_user_id: [@current_user.id, nil]).first
        raise APIError.new(message: "Not included in active delivery trip", status: APIError::RecordInvalid, code: "API00012") if manifest.blank?
      end
    end
  end

  def pickup_attrs(param_attrs, consignment)
    Hash.new.tap do |hash|
      hash[:pickup_notes] = param_attrs[:pickup_notes]
      hash[:lat] = param_attrs[:pickup_lat]
      hash[:lng] = param_attrs[:pickup_lng]
      hash[:pickedup_through] = param_attrs[:pickedup_through].presence || 'DriverApp'
      hash[:number_generated_from_lr_range_id] = param_attrs[:number_generated_from_lr_range_id]
      hash[:ref1] = param_attrs[:ref1] if param_attrs[:ref1].present?
      if consignment.is_draft?
        [:number, :weight, :weight_measure, :ref_1, :provided_service_option_id].each{|k| hash[k] = param_attrs[k]}
        hash[:payment_mode] = param_attrs[:payment_mode].presence || consignment.payment_mode
        hash[:risk] = param_attrs[:risk].present? ? param_attrs[:risk]&.to_s.try(:downcase) : consignment.risk_at
        if param_attrs[:consignee_address_id].present?
          hash[:consignee_address_id] = param_attrs[:consignee_address_id]
          facility = Facility.find(param_attrs[:consignee_address_id])
          if facility.present?
            hash[:consignee_address_name] = facility&.name
            hash[:consignee_company_id] = facility&.company_id
            hash[:consignee_company_name] = facility&.company_name
            hash[:consignee_name] = facility&.primary_user_name
            hash[:consignee_pin] = facility&.pin
            hash[:consignee_address_line1] = facility&.address_line1
            hash[:consignee_address_line2] = facility&.address_line2
            hash[:consignee_state] = facility&.state 
            hash[:consignee_city] = facility&.city
          end
        else
          hash[:consignee_address_name] = param_attrs[:consignee_address_name] if param_attrs[:consignee_address_name].present?
          hash[:consignee_company_name] = param_attrs[:consignee_company_name] if param_attrs[:consignee_company_name].present?
          hash[:consignee_name] = param_attrs[:consignee_name] if param_attrs[:consignee_name].present?
          hash[:consignee_pin] = param_attrs[:consignee_pin] if param_attrs[:consignee_pin].present?
          city, state = PinCode.get_city_state_for(param_attrs[:consignee_pin]) if param_attrs[:consignee_pin].present?
          hash[:consignee_state] = state if state.present?
          hash[:consignee_city] = city if city.present?
          hash[:consignee_address_line1] = param_attrs[:consignee_address_line1] if param_attrs[:consignee_address_line1].present?
          hash[:consignee_address_line2] = param_attrs[:consignee_address_line2] if param_attrs[:consignee_address_line2].present?

        end
        if param_attrs[:consignment_contents].present? && param_attrs[:consignment_contents].is_a?(Array)
          hash[:lr_contents_attributes] = param_attrs[:consignment_contents]
          hash[:lr_contents_attributes].reject{ |v| v['units'] == "" } if hash[:lr_contents_attributes].present?
        end

        hash[:consignment_invoice_attributes] = param_attrs[:consignment_invoices] if param_attrs[:consignment_invoices].present? && param_attrs[:consignment_invoices].is_a?(Array)
        if param_attrs.keys.include?("special_services")
          _spl_service_attrs = get_special_service_attributes(param_attrs[:special_services], consignment)
          hash[:special_service_lines_attributes] = _spl_service_attrs unless _spl_service_attrs.nil?
          is_cod = (param_attrs[:special_services].presence || []).include?(SpecialService::COD_SPECIAL_SERVICE)
          hash[:consignment_invoice_attributes].each { |h| h[:cod_amount] = h[:invoice_value].to_f if h[:cod_amount].to_f == 0.0 } if is_cod
        end

      end
    end
  end

  def get_special_service_attributes(in_special_services, consignment)
    return [] if in_special_services.blank? # if empty array all existing special services to be removed
    eligible_spl_services = consignment.provided_service_option&.special_services.presence || []
    attrs = []
    in_special_services.each do |in_ss_name|
      spl_svc = eligible_spl_services.detect { |ss| ss.name == in_ss_name }
      attrs << {special_service_id: spl_svc.id } if spl_svc.present?
    end
    attrs
  end

  def delivery_attrs(param_attrs, consignment)
    #signature
    #delivery lat/lng
    #delivery pic
    #delivery contact phone
    if param_attrs['auto_set_to_current_time'].present?
      auto_set_to_current_time = param_attrs['auto_set_to_current_time'] == "false" ? false : true
    else
      auto_set_to_current_time = true
    end
    
    Hash.new.tap do |hash|
      hash["delivered_to_contact_name"] = get_delivered_to_contact_name(param_attrs["delivered_to_contact_name"], consignment)
      if param_attrs['delivered_to_contact_phone_number'].present?
        hash["delivered_to_contact_name"] += " (#{param_attrs['delivered_to_contact_phone_number']})"
      end
      hash["delivered_at_location"] = param_attrs["delievered_at_location"].presence || consignment.destination_full_name
      hash["delivered_at"] = get_valid_time_for(param_attrs['delivered_at'], auto_set_to_current_time )
      hash['delivered_through'] = param_attrs['delivered_through'].presence || 'LastMileMobileApp'
      hash["delivery_notes"] = param_attrs["delivery_notes"]
      hash["temperature"] = param_attrs["temperature"].presence
      hash['delivery_lat'] = param_attrs['delivery_lat'].presence
      hash['delivery_lng'] = param_attrs['delivery_lng'].presence
      hash['delivery_ref1'] = param_attrs['delivery_ref1'].presence
      hash['delivery_ref2'] = param_attrs['delivery_ref2'].presence
      hash['delivery_ref1_type'] = param_attrs['delivery_ref1_type'].presence
      hash['delivery_ref2_type'] = param_attrs['delivery_ref2_type'].presence
      hash["skip_late_delivery_reason"] = param_attrs['skip_late_delivery_reason'].presence || 'true'
      hash["reason_for_delay_code_id"] = param_attrs['reason_for_delay_code_id'].presence
      hash["pending_charge_updates"] = false
      hash["current_user_id"] = @current_user.id
      hash["skip_dispatch_date_validation"] = param_attrs['skip_dispatch_date_validation'].presence || 'true'
      if consignment.seal_number_required?
        hash["is_seal_intact"] = param_attrs['seal_intact']
        hash["is_seal_mismatch"] = param_attrs['seal_mismatch']
        hash["actual_seal_number"] = param_attrs['actual_seal_number']
      end
      if param_attrs["delivery_exception"].try(:strip).try(:upcase) == "Y"
        if consignment.delivery_by_package_scan?
          delivered = consignment.number_of_damaged_and_short_packages[Lr::DELIVERED_SAFELY]
          damaged = consignment.number_of_damaged_and_short_packages[Lr::DAMAGED]
        else
          delivered = param_attrs["delivered_packages"].to_i
          damaged = param_attrs["damaged_packages"].to_i
        end
        if consignment.number_of_packages < delivered
          raise APIError.new(message: "Cannot deliver more than #{consignment.number_of_packages} packages", status: APIError::RecordInvalid, code: "API00015") 
        elsif delivered < damaged
          raise APIError.new(message: "Number of damaged packages should be less than delivered packages", status: APIError::RecordInvalid, code: "API00016") 
        end
        labels = param_attrs["labels"]
        hash["lr_contents_attributes"] = get_lr_contents_attributes(consignment.contents, delivered, damaged, labels)
      end
      if consignment.is_cod?
        hash['cod_payment_attributes'] = Hash.new
        is_cod_payment_received = ["y", "true", "yes"].include?(TranstechHelper.sanitize_xlsx_str(param_attrs['cod_payment_received']).to_s.downcase)
        raise APIError.new(message: "Please confirm COD Payment received", status: APIError::RecordInvalid, code: "API00015") unless is_cod_payment_received
        code_payment_mode = CodPayment.cod_payment_modes('PaymentModeType', current_company, 'Receipt').detect{|cpm| cpm.downcase == TranstechHelper.sanitize_xlsx_str(param_attrs['cod_payment_mode']).to_s.strip.downcase}
        raise APIError.new(message: "Please enter valid COD payment mode", status: APIError::RecordInvalid, code: "API00015") if code_payment_mode.blank?
        hash['cod_payment_attributes']['ref1'] = TranstechHelper.sanitize_xlsx_str(param_attrs['cod_payment_ref1']).to_s.strip
        hash['cod_payment_attributes']['ref2'] = TranstechHelper.sanitize_xlsx_str(param_attrs['cod_payment_ref2']).to_s.strip
        hash['cod_payment_attributes']['is_payment_received'] = is_cod_payment_received
        hash['cod_payment_attributes']['payment_mode'] = code_payment_mode
        hash['cod_payment_attributes']['system_payment_mode'] = CodPayment.payment_mode_by_name("PaymentModeType", current_company, code_payment_mode).try(:reference_1)
      end
    end
  end

  def get_delivered_to_contact_name(delivered_to_contact=nil, consignment)
    return delivered_to_contact if delivered_to_contact.present?
    return consignment.consignee_name if consignment.consignee_name.present?
    return consignment.consignee_company_name.present? && consignment.consignee_company_name != CONSUMER_COMPANY ? consignment.consignee_company_name : "Consignee"
  end

  def delivery_attempt_attrs(param_attrs)
    param_attrs = {} if param_attrs.blank?
    Hash.new.tap do |hash|
      hash["delivery_attempt_failed"] = true
      hash["current_user_id"] = @current_user.id
      hash["delivered_at"] = get_valid_time_for(param_attrs["recorded_at"].presence)
      hash["delivery_notes"] = get_exception_note(param_attrs["reason_code"], param_attrs["exception_notes"])
      hash['delivery_attempt_reason_code_id'] = CategoryCode.find_by_name_and_category(param_attrs["reason_code"], "DeliveryExceptionCode").try(:id)
      hash["delivery_reported_by"] = @current_user.name
      hash['delivery_lat'] = param_attrs['exception_lat'].presence
      hash['delivery_lng'] = param_attrs['exception_lng'].presence
    end
  end

  def pickup_attempt_attrs(param_attrs)
    param_attrs = {} if param_attrs.blank?
    Hash.new.tap do |hash|
      hash[:description] =  get_exception_note(param_attrs["reason_code"], param_attrs["exception_notes"])
      hash[:occurred_at] = get_valid_time_for(param_attrs["recorded_at"].presence)
      hash[:lat] = param_attrs['exception_lat'].presence
      hash[:lng] = param_attrs['exception_lng'].presence
    end
  end

  def get_valid_time_for(time, auto_set_to_current_time = true)
    current_time = Time.current
    return current_time unless time.present? && (time.is_a?(String) || time.is_a?(Time))
    time = Time.zone.parse(time) if time.is_a?(String)
    auto_set_to_current_time && time > current_time ? current_time : time

  end

  def get_exception_note(reason_code, note)
    reason_for_delay_text = ''
    reason_for_delay_text = CategoryCode.find_by_id(reason_code).try(:name) if reason_code.present? && note.blank?
    reason_for_delay_text.presence || [reason_code, note].reject(&:blank?).join(" - ").presence || "Delivery Attempt Failed"
  end

  def get_lr_contents_attributes(contents, delivered, damaged, labels)
    return {} if contents.blank? || delivered < 0 || damaged < 0 || delivered + damaged == 0
    Hash.new.tap do |outer|
      contents.each_with_index do |content, index|
        outer[index.to_s] = Hash.new.tap do |inner|
          inner["id"] = content.id
          inner["units"] = content.units
          if labels.present?
            inner["units_delivered"] = content.units_delivered
            inner["units_damaged"] = content.units_damaged
          else
            total = content.units
            inner["units_delivered"] = (total >= delivered) ? delivered : total
            delivered -= inner["units_delivered"]
            inner["units_damaged"] = (inner["units_delivered"] >= damaged) ? damaged : inner["units_delivered"]
            damaged -= inner["units_damaged"]
          end
        end
      end
    end
  end

  def get_attributes_for_hold(attrs)
    clean_attrs = Hash.new
    attrs.each do |attr|
      clean_attrs[attr[0]] = TranstechHelper.sanitize_xlsx_str(attr[1])
    end
    company = ConsignmentImportHelper.get_shipper_company(clean_attrs, current_company)
    o = OpenStruct.new(:hold_type => clean_attrs['hold_type'], :remarks=>clean_attrs['notes'])
    attrs['hold_attributes'] = {'hold_type'=>o.hold_type, 'remarks'=>o.remarks}
    consignments = []
    if clean_attrs['delivery_number'].present?
      consignments = ConsignmentInvoice.where(shipper_id: company.try(:id)).
                                        where(delivery_order_number: clean_attrs['delivery_number']).
                                        map{|a| a.lr}.
                                        select{|a| !['canceled', 'delivered'].include?(a.state)}
                                        
      consignments = consignments.select{|a| a.number == clean_attrs['consignment_number']}.flatten.compact if clean_attrs['consignment_number'].present? && consignments.present?
    elsif clean_attrs['consignment_number'].present?
      consignments = Lr.where(number: clean_attrs['consignment_number']).
                        select{|a| !['canceled', 'delivered'].include?(a.state)}

      consignments = consignments.map(&:master_lr).select{|a| a.shipper_id == company.try(:id)}
      consignments = consignments.map(&:consignment_invoice).flatten.compact.select{|a| a.delivery_order_number == clean_attrs['delivery_number']}.map(&:lr).flatten.compact if clean_attrs['delivery_number'].present? && consignments.present?
    end

    return company, attrs['hold_attributes'], consignments
  end

  def get_consignment_for_attachment(lr_number, do_number)
    lr = Lr.where(service_provider_id: current_company.id).where(:number => lr_number).uncanceled.try(:first) if lr_number.present?
    lr = Lr.where(shipper_id: current_company.id).where(:number => lr_number).uncanceled.try(:first) if lr_number.present? && lr.blank?
    lr_arr = ConsignmentInvoice.find_lrs_by_delivery_order_number(do_number).select{|ci| !ci.lr.canceled? } if lr.blank? && do_number.present?
    lr = lr_arr.first.lr if lr_arr.present?
    return lr
  end


  def get_payment_attrs(attrs)
    if attrs[:payment_entity_id].blank? && attrs[:payment_entity_number].present?
      attrs[:payment_entity_id] = Lr.where(number: attrs[:payment_entity_number]).where('state != ?', Lr::CANCELED).last.try(:master_lr).try(:id)
    end
    attrs[:payment_entity_type] = 'TransportOrder'
    lr = Lr.find(attrs[:payment_entity_id])&.master_lr
    raise APIError.new(message: "Consignment not found", status: APIError::RecordNotFound) unless lr.present? && current_user.has_access?(lr)
    raise APIError.new(message: "Payment can't be made for this LR", status: APIError::RecordInvalid) unless lr.payment_enabled? && (lr.edit_charge? || lr.invoice&.submitted?)

    lr = lr.to_pay_payable if (lr.is_prepaid_lr? || lr.is_master_to_pay?) && lr.respond_to?(:to_pay_payable)
    attrs[:payment_date] = get_valid_time_for(attrs[:payment_date])
    attrs[:payment_type] = Payment::PAYMENT_TYPES.detect{|type| type == attrs[:payment_type].try(:downcase).try(:underscorize)}
    attrs[:payment_mode] = CategoryCode.codes_for('PaymentModeType', current_company, true).detect{|mode| mode.try(:downcase) == attrs[:payment_mode].try(:downcase)}
    attrs[:system_payment_mode] = Payment.payment_mode_by_name('PaymentModeType', current_company, attrs[:payment_mode]).try(:reference_1) if attrs[:payment_mode].present?
    attrs[:payor_id] ||= lr.get_payment_payor(current_company)&.id
    attrs[:payee_id] ||= lr.get_payment_payee(current_company)&.id
    attrs[:status] ||= "Paid"
    return attrs, lr
  end

  def generate_package_items_for(attrs=[], _is_system_recorded = false)
    return false if @lr.blank?
    attrs = get_package_items_attrs(@lr.display_lr_contents, attrs)
    raise APIError.new(message: "Invalid input!", status: APIError::RecordInvalid, code: "API00011") if attrs.blank?
    generated_through = 'API'
    PackageItem.transaction do
      attrs.each do |lr_content, barcodes|
        raise APIError.new(message: "Could not determine product for #{barcodes.join(', ')}", status: APIError::RecordInvalid, code: "API00011") if lr_content.blank?
        raise APIError.new(message: "Barcodes should not be more than #{lr_content.no_of_packages} Pkgs count for #{lr_content.product_name}", status: APIError::RecordInvalid, code: "API00011") if barcodes.size > lr_content.no_of_packages.to_i 
        _package_items = lr_content.package_items
        if _package_items.blank? || (barcodes.size.to_i <= (lr_content.no_of_packages.to_i - _package_items.size.to_i))
          barcodes.each do |barcode| 
            package_item = lr_content.package_items.new(label: barcode, lr_id: lr_content.lr_id, product_id: lr_content.product_id, shipper_id: lr_content.lr.shipper_id, service_provider_id: lr_content.lr.service_provider_id, provider_id: current_user.company_id, is_system_recorded: _is_system_recorded, generated_through: generated_through)
            package_item.save!
          end
        else
          raise APIError.new(message: "Already Barcodes created for #{lr_content.product_name}", status: APIError::RecordInvalid, code: "API00011")
        end
      end
    end
  end

  def get_package_items_attrs(lr_contents, attrs=[])
    _pkg_items = {}
    lr_contents.map{|lc| _pkg_items[lc] = []}
    unit_wise_lr_contents = lr_contents.map{|lc| (lc.no_of_packages - lc.package_items.size).times.map{|i| lc}}.flatten.compact
    _attrs = attrs[:package]
    _attrs = [_attrs] if _attrs.is_a?(Hash)
    PackageItem.transaction do
      _attrs.each_with_index do |_pkg_item_h, index|
        _pkg_item_h = _pkg_item_h.to_h.inject({}) { |m, (k,v)| m[k.gsub('-','_').to_sym] = v; m }
        if _pkg_item_h[:content_id].present? || _pkg_item_h[:product_name].present?
          lr_content = lr_contents.detect{|lc| (lc.id == _pkg_item_h[:content_id]) || ([lc.product.try(:display_name), lc.product_name, lc.product.try(:name)].include?(_pkg_item_h[:product_name]))}
          if lr_content.blank?
            lr_content = lr_contents.detect{ |lc| _pkg_item_h[:product_name].try(:downcase).match(/(#{lc.product.try(:display_name).try(:downcase)})|(#{lc.product_name.try(:downcase)})|(#{lc.product.try(:name)})/)} if lr_content.blank?
          end
        else
          lr_content = (lr_contents.size == 1 ? lr_contents.first : unit_wise_lr_contents.try(:[], index))
        end
        raise APIError.new(message: "Unable to find product", status: APIError::RecordInvalid, code: "API00011") if lr_content.blank?
        _pkg_items[lr_content] << _pkg_item_h[:label]
        (lr_contents = lr_contents - [lr_content]) if lr_content.no_of_packages <= _pkg_items[lr_content].size
      end
    end
    _pkg_items
  end

  def get_package_items_xml
    return if @lr.blank?
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('packages') do |package_items_proc|
        rec.display_lr_contents.each do |lr_content|
          (1..lr_content.no_of_packages.to_i).to_a.each do |index|
            package_items_proc.tag!('package') do |package_item_proc|
              package_item_proc.tag!("label", lr_content.package_items[index.to_i - 1].try(:label))
              package_item_proc.tag!("product-name", lr_content.product_name)
              package_item_proc.tag!("content-id", lr_content.id)
            end
          end
        end
      end
    end
    return @lr.to_xml(only: [:id, :number], procs: _proc, root: :lr)
  end

  def get_package_details_for_lr_xml(lr, package_label=nil, print_all_labels=false)
    
    return if lr.blank?
    raise APIError.new(message: "No package items present for consignment", status: APIError::RecordNotFound, code: "API00085") if lr&.display_package_items.blank?
    raise APIError.new(message: "Cannot fetch package details, all package labels not created for consignment", status: APIError::RecordInvalid, code: "API00011") if lr&.display_package_items.present? && lr.display_package_items.size != lr.number_of_packages  
    lr_attributes =  [:number_of_packages, :ref1, :invoice_number, :serving_facility_code, 
                      :pickup_branch_code, :consignee_city, :consignor_city]
    _proc = Proc.new do |op, rec|
      destination_code = rec&.serving_facility_code.present? ? rec&.serving_facility_code + " - " : rec&.serving_facility_name + "- "
      origin_code = rec&.pickup_branch_code&.present? ? rec&.pickup_branch_code + " - " : rec&.pickup_branch_facility_name + "- "
      op[:builder].tag!('serving_facility_at_origin_details', origin_code + rec&.consignor_city)
      op[:builder].tag!('serving_facility_at_destination_details', destination_code + rec&.consignee_city)
      op[:builder].tag!('pickup_branch_facility_name', rec&.pickup_branch_facility_name)
      op[:builder].tag!('serving_facility_name', rec&.serving_facility_name)
      op[:builder].tag!('consignee_company_name', rec&.consignee_company_name)
      op[:builder].tag!('consignee_pin', rec&.consignee_pin)
      op[:builder].tag!('created_at', TranstechHelper.notify_date_24hr_Clock(rec&.created_at))
      op[:builder].tag!('driver_app_package_label_print_template', rec&.shipper&.driver_app_label_print_template)
      op[:builder].tag!('packages') do |package_items_proc|
        package_count = 0
        rec&.display_lr_contents&.each do |lr_content|
          (1..lr_content.no_of_packages.to_i).to_a.each do |index|
            package_count += 1
            
              if print_all_labels
                package_items_proc.tag!('package') do |package_item_proc|
                  package_item_proc.tag!("label", lr_content.package_items[index.to_i - 1].try(:label))
                  package_item_proc.tag!("product-name", lr_content&.product_name)
                  package_item_proc.tag!("position", "#{package_count}" + "/"+"#{rec&.number_of_packages}")
                end
              else
                if package_label.present? && package_label&.downcase == lr_content.package_items[index.to_i - 1].try(:label).try(:downcase)
                  package_items_proc.tag!('package') do |package_item_proc|
                    package_item_proc.tag!("label", lr_content.package_items[index.to_i - 1].try(:label))
                    package_item_proc.tag!("product-name", lr_content&.product_name)
                    package_item_proc.tag!("position", "#{package_count}" + "/"+"#{rec&.number_of_packages}")
                  end 
                end 
              end 
            
          end
        end
      end
    end
    return lr.to_xml(only: [:number, :id, :payment_mode], procs: _proc, methods: lr_attributes,root: :lr)
  end

  def validate_lr(number, lr)
    message = ""
    if lr.blank?
      message ="Invalid LR #{number}"
    elsif ["delivered", "canceled"].include?(lr.state)
      message ="Lr #{number} already Delivered/Canceled"
    elsif !(lr.can_record_delivery_offline?)
      message ="Lr #{number} cannot be delivered"
    elsif lr.can_be_dispatched?
      message ="Lr #{number} is not dispatched"
    elsif !lr.can_be_delivered?
      message ="Lr #{number} cannot be delivered"
    end
    message
  end

  def get_dispatch_attribute(consignment)
    raise APIError.new(message: "Can't dispatch this Consignment# #{consignment.number}. ", status: APIError::RecordInvalid, code: "API00011") unless consignment.can_be_dispatched?
    raise APIError.new(message: "#{consignment.first_step_lr_errors.join(', ')}. ", status: APIError::RecordInvalid, code: "API00011") unless consignment.first_step_lr_errors.blank?
    _facility = params[:event]["dispatched_at_location"].to_s.downcase
    if _facility.present?
      eligible_facility_ids = consignment.event_location_facility_list(current_user, Event::DISPATCHED).map(&:last)
      _facility = Facility.where(id: eligible_facility_ids).detect{|f| [f.id.to_s, f.name.downcase, f.code].include?(_facility)}
    end
    raise APIError.new(message: "Facility input is blank or invalid ", status: APIError::RecordInvalid, code: "API00011") if _facility.blank?
    event_hash = {event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(consignment.class.name, Event::DISPATCHED).try(:id),
                    event_location_facility_id: _facility.try(:id),
                    occurred_at: params[:event][:dispatched_at].try(:to_datetime).presence || Time.now,
                    reported_by: params[:event][:reported_by].presence || @current_user.try(:name),
                    location_type: consignment.default_event_city(Event::DISPATCHED),
                    description: "API dispatch | #{params[:event][:notes]}"
                  }
  end

end
