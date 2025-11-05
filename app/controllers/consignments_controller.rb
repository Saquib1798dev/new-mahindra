class ConsignmentsController < DesktopController
  before_action :login_required, :except => [:track_shipment]
  before_action :service_provider_login_required,     :except => [:index,:edit_consignor_details,:update_consignor_details,:edit_consignee_detail,:update_consignee_detail, :show, :record_event, :event_update, :attach_doc, :search,
                                                                  :record_delivery, :delivery_update, :doc_update, :print, :print_picklist, :print_labels, :print_partial_package_labels,
                                                                  :edit_invoice, :edit_ewaybill, :invoice_update, :invoice_update_in_ci, :get_package_items, :delete_package_item, :delete_all_package_items, :add_package_item, :create_package_item,
                                                                  :edit_barcoded_items, :update_barcoded_items, :delete_barcoded_item, :add_multiple_package_items, :create_multiple_package_items,
                                                                  :cancel_secondary_form, :cancel_secondary,:split_lrs,:remove_dos,:confirm_remove_dos, :edit_consignment_description, :update_consignment_description,
                                                                  :cancel, :cancel_form, :track_shipment, :record_pick_details, :pick_details_update, :unpick, :bulk_add_invoice,
                                                                  :edit_delivered_consignment, :update_edited_consignment, :confirm_lr_form, :confirm_lr, :confirm_lr_form_new, :confirm_lr_new, :draft_lr_details, :new_additional_lr, :create_additional_lr,
                                                                  :close_form, :close, :record_return, :return_update, :split_form, :split, :consolidate_split_lr_form, :consolidate, :request_rto_form, :request_rto, :dispatch_form , :add_vehicle_details, :update_vehicle_details, :nullify_master_package_labels_for_all_package_items, :print_master_package_labels, :edit_delivery_appointment, :update_delivery_appointment, :feedback_details,
                                                                  :edit_branch_form, :consolidate_draft_lr_form, :consolidate_draft_lrs, :edit_do_number, :do_number_update_in_ci]
  before_action :set_from
  before_action :set_menu_to_bookings,                :except => [:deliveries, :show, :record_event, :event_update, :search, :index,
                                                                  :edit_hold_status, :remove_hold_status, :edit_secondary_service_provider]
  before_action :only => [:edit_hold_status, :update_hold_status] {|c| c.authorize_filter([:add_consignment_hold, :edit_hold]) }
  before_action :only => [:new_from_manifest, :create_from_manifest] {|c| c.authorize_filter(:can_create_consignments_on_manifest) }
  before_action :only => [:edit_service, :service_update] {|c| c.authorize_filter([:can_edit_service_on_consignments, :can_edit_special_service_on_consignments])}
  before_action :only => [:cancel, :cancel_form] {|c| c.authorize_filter(:cancel_consignment) }
  before_action :only => [:close, :close_form] {|c| c.authorize_filter(:close_consignment) }
  before_action :only => [:new, :create] {|c| c.authorize_filter([:record_turbo_consignment, :book_turbo_consignment, :book_turbo_outsourced_consignment, :book_turbo_outsourced_manual_consignment]) }
  before_action :only => [:email, :email_form] {|c| c.authorize_filter(:email_lr) }
  before_action :only => [:print] {|c| c.authorize_filter(:generate_lr_print) }
  before_action :only => [:search] {|c| c.authorize_filter(:search_consignments) }
  before_action :only => [:split, :split_form] {|c| c.authorize_filter(:split_consignment) }
  before_action :only => [:consolidate, :consolidate_split_lr_form] {|c| c.authorize_filter(:can_consolidate_split_lrs) }
  before_action :only => [:consolidate, :consolidate_draft_lr_form] {|c| c.authorize_filter(:can_consolidate_draft_lrs) }
  before_action :only => [:show, :index, :deliveries, :edit_invoice, :edit_ewaybill, :cancel_secondary, :confirm_lr_new, :confirm_lr_form_new] {|c| c.authorize_filter(:view_consignments) }
  before_action :only => [:record_event] {|c| c.authorize_filter(:record_events) }
  before_action :only => [:bulk_record_delivery_criteria, :record_delivery] {|c| c.authorize_filter(:record_delivery) }
  before_action :only => [:deps_incident_form, :deps_incident, :get_deps_incidents] {|c| c.authorize_filter(:manage_deps) }
  before_action :only => [:edit_do_number, :do_number_update_in_ci] {|c| c.authorize_filter(:can_edit_do_number) }

  before_action :set_menu_to_deliveries,              :only   => [:deliveries]
  before_action :set_menu_to_deliveries_or_bookings,  :only   => [:search, :show]
  before_action :set_menu,                            :only   => [:record_event, :event_update, :remove_hold_status,
                                                                  :edit_hold_status, :edit_secondary_service_provider]
  before_action :set_menu_on_company_type,            :only   => [:index]
  before_action :get_consignment,                     :only   => [:show,:edit_consignor_details,:update_consignor_details,:edit_consignee_detail,:update_consignee_detail, :edit, :update, :print, :print_picklist, :print_labels, :print_partial_package_labels, :record_event, :event_update,:attach_doc, :doc_update, :record_pickup, :pickup_update, :pickup_attempt, :record_delivery, :delivery_update, :new_facility_pair, :email, :email_form, :create_facility_pair,:update_products_in_confirm,:edit_products_in_confirm, :cancel, :cancel_form, :edit_service, :exempt_eway_bill_process, :submit_exemption, :update_exemption_for_eway_bill, :undo_exempt_eway_bill, :cancel_secondary_form, :cancel_secondary,:split_lrs,:confirm_split_lr, :delete_content, :edit_eta, :update_eta,:remove_dos,:confirm_remove_dos, :edit_barcoded_items, :update_barcoded_items, :delete_barcoded_item, :get_package_items, :delete_package_item, :delete_all_package_items, :add_package_item, :create_package_item, :record_pick_details, :pick_details_update, :unpick, :add_multiple_package_items, :create_multiple_package_items, :service_update, :edit_pickup, :update_pickup,:get_all_events, :transaction_messages, :edit_secondary_service_provider, :update_secondary_service_provider, :update_service_lane, :dispatch_form, :edit_payment_mode, :update_payment_mode, :edit_delivered_consignment, :update_edited_consignment, :record_location, :update_recorded_location, :confirm_lr_form, :confirm_lr, :confirm_lr_form_new, :confirm_lr_new, :fetch_ba_list, :new_additional_lr, :create_additional_lr, :last_five_events, :draft_lr_details, :move_delivery_orders, :edit_shipper, :update_shipper, :close_form, :close, :fetch_ba_list_new, :record_return, :return_update, :split_form, :split, :consolidate_split_lr_form, :consolidate, :request_rto_form, :request_rto, :edit_delivery_or_dispatch_date, :update_delivery_or_dispatch_date, :edit_delay_reason, :update_delay_reason, :remove_last_mile_child_lr, :edit_lr_number,:edit_notes,:update_notes,:update_lr_number, :map , :add_vehicle_details , :update_vehicle_details, :edit_consignment_description, :update_consignment_description, :edit_consignment_type, :update_consignment_type, :nullify_master_package_labels_for_all_package_items, :print_master_package_labels,:get_internal_consignment_pods, :add_pods, :print_pods, :remove_cod_form, :remove_cod, :trigger_eway_bill_validation, :trigger_eway_bill_for_single_ci, :weight_volume_details_for_lr, :feedback_details, :deps_incident_form, :deps_incident, :get_deps_incidents, :edit_branch_form, :update_branch, :edit_tracking_mobile_number, :update_tracking_mobile_number, :consolidate_draft_lr_form, :consolidate_draft_lrs, :refresh_ewb_ownership, :get_package_label_print_layout, :edit_consignment_risk_at, :update_consignment_risk_at, :consignment_invoice_exempt_eway_bill, :consignment_invoice_undo_exempt_eway_bill, :ugc_notice_print, :vehicle_left, :update_google_distance]
  before_action :get_master_consignment,              :only   => [:edit_hold_status, :update_hold_status, :edit_invoice, :edit_ewaybill, :invoice_update, :invoice_update_in_ci,
                                                                  :edit_delivery_appointment, :update_delivery_appointment, :master_to_pay_info, :remove_hold_status, :edit_do_number, :do_number_update_in_ci]
  protect_from_forgery                                :except => [:compute_charge]
  before_action :only => [:edit] {|c| c.authorize_filter([:edit_consignment_before_dispatch, :edit_after_dispatch])}
  before_action :only => [:fetch_ba_list_new, :fetch_facility_data, :fetch_special_services, :get_all_events, 
                          :get_package_items, :invoice_update_in_ci, :master_to_pay_info, :refresh_consignee_facilities_list,
                          :refresh_consignor_facilities_list, :refresh_permits_list, :refresh_vehicles_list, :request_rto_form,
                          :update, :update_secondary_service_provider, :update_service_lane, :refresh_service_list]  {|c| c.authorize_filter(nil, skip_check=true)} #Log the entry & skip_check

  before_action :only => [:exempt_eway_bill_process, :submit_exemption, :update_exemption_for_eway_bill, :undo_exempt_eway_bill, :consignment_invoice_exempt_eway_bill, :consignment_invoice_undo_exempt_eway_bill] {|c| c.authorize_filter(:can_record_eway_bill_exemption)}
  before_action :set_oc,                              :only => [:new, :create]

  filter_access_to :request_rto_form, require: :can_request_rto
  filter_access_to :edit_lr_number, require: :can_change_lr_number
  # filter_access_to [:new, :ceate, :new_facility_pair, :create_facility_pair, :record_delivery, :delivery_update], :model => 'Lr' in_place_edit_for :lr, :invoice_number # ideally should not be able to edit after delivery
  # filter_access_to :all, model: 'Lr'

  # GET /consignments
  def index
    if service_provider?
      @consignments = current_user.consignments(params[:page], :outbound)
    elsif shipper?
      @consignments = current_user.consignments(params[:page])
    end
  end

  def dispatch_form
    @event = build_new_event(@consignment, {event_location_facility_id: Event.event_location_facility_list(@consignment, @current_user,  Event::DISPATCHED).first})
    @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@consignment.class.name, Event::DISPATCHED).try(:id)
    render_facebox_block
  end

  # GET /consignments/deliveries
  def deliveries
    @consignments = current_user.consignments(params[:page], :inbound)
  end

  # GET /consignments/new
  def new
    @consignment   =  Lr.build_partial_load_lr_for_service_provider(current_user)
    #@consignment = current_company.lrs.build_lr_for_service_provider(current_user)
    @consignment.serving_facility_at_origin_id = nil
    @consignment.lr_contents.build
    @consignment.is_booking = true if params[:type] == 'booking'
    cc = CategoryCode.code_objects_for_name(params[:consignment_type], "ConsignmentType", current_company.id).first if params[:consignment_type].present?
    params[:oc] = (cc.reference_1 != "INBOUND").to_s if cc.present?
    params[:system_consignment_type] = cc&.reference_1.presence || params[:consignment_type]
    render get_new_template(params[:form_type], params[:oc])
  end

  # POST /consignments/create
  # TODO if new_facility_pair method is invoked, we will have to hop a bit, and
  # therefore will loose create_lr flag. Fix it.
  def create
    @consignment = current_company.lrs.build(params[:lr])
    @consignment.calculate_billable_weight(params[:lr])
    @registered_for_gst = params[:registered_for_gst]
    @gst_number = gst_number = params["toe"]["gst_number"]
    if params[:lr].present? && params[:lr].keys.include?("service_id") && @consignment.errors.blank? #debug to figure out the partial submission
      slot, date = params[:delivery_appointment].present? && params[:delivery_appointment][:slot].split(',')
      inv_numbers = params[:lr][:consignment_invoice_attributes]&.map{|k,v| v["invoice_number"]} || []
      repeated_invoice_number = inv_numbers.count_by{ |e| e }.select { |k, v| v > 1 }.keys
      if  repeated_invoice_number.blank? && (gst_number.blank? || TranstechHelper.valid_gst_number?(gst_number)) && (params["toe"].blank? || @consignment.create_or_update_transport_order_extension!(params["toe"]))  && @consignment.save_with_update_invoice(date,slot)
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @consignment.number, consignment_path(@consignment), "for #{@consignment.shipper_name}")
        if params[:print].present? && params[:print].downcase == "package"
          redirect_to print_labels_consignment_path(@consignment)
        elsif params[:print].present? && params[:print].downcase == "consignment"
          redirect_to  print_consignment_path(@consignment)
        elsif @consignment.outsourced? && !@consignment.is_full_load?
          redirect_to edit_secondary_service_provider_consignment_path(@consignment, booking_and_form_type_hash(@consignment.is_booking?, nil, params[:oc]))
        #elsif !@consignment.distance_present?
          #redirect_to new_facility_pair_consignment_path(@consignment, booking_and_form_type_hash(@consignment.is_booking?))
        elsif current_user.primary_facility.printer.eql?(Facility::PRINTER_LOCAL) && !@consignment.outsourced?
          redirect_to new_consignment_path(booking_and_form_type_hash(@consignment.is_booking?, @consignment.id, params[:oc]))
        elsif current_user.primary_facility.printer.eql?(Facility::PRINTER_SERVER) && !@consignment.outsourced?
          # TODO: send to server for printing
        else
          redirect_to new_consignment_path(booking_and_form_type_hash(@consignment.is_booking?, nil, params[:oc]))
        end
      else
        flash[:error] = "Duplicate invoice numbers entered - #{repeated_invoice_number.join(',')}" if repeated_invoice_number.present?
        flash[:error] = "Invalid GST Number."  if gst_number.present? && !TranstechHelper.valid_gst_number?(gst_number)
        flash[:error] = "Unable to create Lr." if @consignment.errors.blank? && repeated_invoice_number.blank? && (gst_number.blank? || TranstechHelper.valid_gst_number?(gst_number))
        @consignment.attributes = current_company.lrs.build(params[:lr]).attributes #flushing out all default values set by before create/save
        params["consignment_type"]= params["toe"]["consignment_type"]
        params["risk_at"]= params["toe"]["risk_at"]
        @can_call_default_product = @consignment.errors.messages.present? ? @consignment.errors.messages[:lr_contents].present? : false
        render get_new_template(params[:form_type], params[:oc])
      end
    else
      Rails.logger.info("####### consignments/new: Partial submission");
      flash.now[:error] = "Error occurred in saving. Please check values and resubmit"
      render get_new_template(params[:form_type], params[:oc])
    end
  end

  def update_consignment_contents
    @provided_service_option =  ProvidedServiceOption.find_by_id(params[:provided_service_option_id])
    respond_to do |format|
      format.js
    end
  end

  def add_consignment_contents
     customer = current_company.customers.where(id: params[:customer_id]).last
     products = []
     products = customer&.products.select(&:active?) if customer.present?
     products = products.select(&:is_default?).compact
     customer = Company.where(id: params[:sp_id]).last if products.blank? || params[:customer_id].blank?
     products = customer.products.select(&:active?)
     products = products.select(&:is_default?).compact if customer.present?
     @products = products.last(3)
     respond_to do |format|
      format.js
    end
  end
  
  # GET /consignments/:id
  def show
    @pods = @consignment.try(:internal_consignment_pods).includes(:pod, :lr).map(&:pod).compact
    @scanning_audits = @consignment.try(:consignment_scanning_audits).preload(:user, :manifest, :facility)

    @child_lrs = []
    [@consignment, @consignment.child_lrs].flatten.each do |l|
      l.child_lrs.each{|c| @child_lrs.push(c)}
    end
    @supplementary_service_orders = @consignment.supplementary_service_orders
    @credit_or_debit_notes = @consignment.credit_or_debit_notes
    render :action => @consignment.delivered? ? 'show_delivered' : @consignment.dispatched? ? 'show_dispatched' : 'show_created'
  end

  # GET /consignments/:id/edit
  def edit
    @lr_contents = @consignment.lr_contents.select { |s| !s.new_record? }
    render_facebox_block
  end

  def edit_consignor_details
    render_facebox_block
  end

  def generic_customer_list
    generic_customer_ids = current_company.primary_customers.where(is_generic_customer: true).map(&:id)
    generic_customer_ids = generic_customer_ids.map { |id| id.to_s }
    render :json=> { data: generic_customer_ids  }
  end

  def update_consignor_details
    params[:lr][:consignor_company_id] = Company.consumer_company.id if params[:lr][:consignor_company_id].blank?
    params[:lr][:consignor_company_name] = 'CONSUMER' if params[:lr][:consignor_company_name].blank?
    if @consignment.update_attributes(params[:lr])
      if SidekiqWorker.is_worker_active?(ComputeRateOfflineWorker)
        Rails.logger.info("consignments-controller---ComputeRateOfflineWorker---")
        ComputeRateOfflineWorker.perform_async(@consignment.id)
        Rails.logger.info("consignments-controller---compute_rate_offline---")
      else
        @consignment.send_later(:compute_rate_offline)
      end
      flash[:notice] = "Consignor Details Successfully updated"
      redirect_to consignment_path(@consignment)
    else
      render :edit_consignor_details
    end
  end

  def edit_consignee_detail
    render_facebox_block
  end

  def update_consignee_detail
    params[:lr][:consignee_company_id] = Company.consumer_company.id if params[:lr][:consignee_company_id].blank?
    params[:lr][:consignee_company_name] = 'CONSUMER' if params[:lr][:consignee_company_name].blank?
    if @consignment.update_attributes(params[:lr])
      if SidekiqWorker.is_worker_active?(ComputeRateOfflineWorker)
        Rails.logger.info("consignments-controller---ComputeRateOfflineWorker---")
        ComputeRateOfflineWorker.perform_async(@consignment.id)
        Rails.logger.info("consignments-controller---compute_rate_offline---")
      else
        @consignment.send_later(:compute_rate_offline)
      end
      flash[:notice] = "Consignee Detail Successfully updated"
      redirect_to consignment_path(@consignment)
    else
      render :edit_consignee_detail
    end
  end

    def weight_volume_details_for_lr
     @total_weight_volume = @consignment.weight_and_volume_by_product_category
     render_facebox_block
    end

  def edit_consignment_description
    render_facebox_block
  end

  def update_consignment_description
    if !@consignment.delivered?

      lr_cont_params = params[:lr][:lr_contents_attributes].to_h
      lr_cont_params.each do |k, v|
         lr_cont_params.delete(k) unless v[:id].nil? || @consignment.lr_contents.select{|lrc| lrc.id.to_s == v[:id]}.present?
      end
      lr_con_unit_with_zero = lr_cont_params.detect{|k,v| k if v[:id].present? && v[:units].to_f < 1}
      if lr_con_unit_with_zero.blank?
        params[:lr][:lr_contents_attributes] = lr_cont_params
        if @consignment.record_change(params[:lr])
          flash[:notice] = "Successfully Consignment Description updated."
          redirect_to consignment_path(@consignment)
        else
          flash[:error] = "Failed in Consignment Description update"
          render :action => 'edit_consignment_description'
        end
      else
        flash[:error] = " #{ lr_con_unit_with_zero.last['units']} Invalid Units"
        render :action => 'edit_consignment_description'
      end
    else
      flash[:notice] = "Sorry, you cannot edit consignment after delivery."
      redirect_to consignment_path(@consignment)
    end
  end

  # PUT /consignments/:id/update
  def update
    if !@consignment.delivered?
      if params[:lr].present?
        params[:lr][:consignor_city], params[:lr][:consignor_state] = split_city_state(params[:lr][:consignor_city])
        params[:lr][:consignee_city], params[:lr][:consignee_state] = split_city_state(params[:lr][:consignee_city])
      end

      lr_cont_params = params[:lr][:lr_contents_attributes]
      lr_cont_params.to_a.each do |k, v|
         lr_cont_params.delete(k) unless v[:id].nil? || @consignment.lr_contents.select{|lrc| lrc.id.to_s == v[:id]}.present?
      end

      if @consignment.record_change(params[:lr])
        flash[:notice] = "Successfully updated consignment."
        redirect_to consignment_path(@consignment)
      else
        flash[:error] = "Update failed"
        render :action => 'edit'
      end
    else
      flash[:notice] = "Sorry, you cannot edit consignment after delivery."
      redirect_to consignment_path(@consignment)
    end
  end

  # GET /consignments/:id/record_event
  def record_event
    @event  = @consignment.build_new_event(current_user)
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  # GET /consignments/:id/get_all_events
  def get_all_events
    @events = @consignment.all_events(current_user)
    respond_to do |format|
      format.js
    end
  end

  def transaction_messages
    @messages = @consignment.all_message_details_for(current_company)
    respond_to do |format|
      format.js
    end
  end

  # POST /consignments/:id/event_update
  def event_update
    reason_code = CategoryCode.find_by_id(params["event"]["operational_reason_code_id"]) if  params["event"]["operational_reason_code_id"].present?
    params[:event][:description] = modify_description(params[:event][:description], reason_code, params[:event][:event_type])

    if @consignment.is_a?(VehicleOrder)
      params[:event][:event_type] = params[:event_type]
      params[:event][:event_master_record_id] = params[:event_master_record_id]
    end  

    @event = @consignment.events.new(get_event_attrs(params))
    pod_consignment = @consignment.outsourced_from_lr.presence || @consignment
    begin
      if pod_consignment.validate_pod_status(params[:event][:event_master_record_id]) && @event.valid?
        TransportOrder.transaction do
          if params[:event].key?(:seal_number)
            pod_consignment.set_seal_number(@event.seal_number, @event.seal_number2)
            description = @event.seal_number.present? ? "Seal# #{@event.seal_number}." : ""
            description = description +','+"Seal2# #{@event.seal_number2}." if @event.seal_number2.present?
            @event.description = @event.description.present? ? "#{description} ( #{@event.description} )" : description
          end
          @event.save!
          update_eventable_params(params, @event)
          _count = @consignment.events.where(event_type: Event::DELIVERY_ATTEMPT_FAILED).count

          [@consignment, @consignment.master_lr].compact.uniq.map do |_lr|
             _lr.create_or_update_transport_order_extension!(delivery_attempt_count: _count, delivery_attempt_reason_code_id: reason_code.try(:id))
          end

          update_manifest_lr(@consignment, @event, reason_code)
          process_pod_updates(pod_consignment, params[:event]) unless @consignment.outsourced_from_lr.present?
        end

        flash[:notice] = "Successfully recorded event update."
        redirect_back_or_default(redirect_path_after_dispatch_challan(@consignment))
      else
        if @consignment.is_a?(VehicleOrder)
          redirect_to show_vo_dispatch_form_vehicle_order_path 
        else
          flash[:error] = "Please select valid event."
          render :action => 'record_event'
        end
      end
    rescue Exception => e
      flash[:error] = e.message
      if @event.present? && @event.event_type == Event::DISPATCHED 
        render :action => 'dispatch_form' 
      else 
        redirect_back_or_default(redirect_path_after_dispatch_challan(@consignment))
      end
    end
  end


   def redirect_path_after_dispatch_challan(consignment)
    return params[:return_url] if params[:return_url].present?
    consignment_path(consignment)
   end

  # GET /consignments/:id/record_delivery
  def record_delivery
    @consignment.delivered_at = Time.current
    @barcoded_items = @consignment.barcoded_items.map { |item| item.received = true; item }
    @lr_contents = @consignment.display_lr_contents.presence || (@consignment.requestable.respond_to?(:display_lr_contents) ? @consignment.requestable.display_lr_contents : [])
    render :action => "record_#{receipt_or_delivery(@consignment)}"
  end

  def challan_based_record_delivery
    @challan,@consignment = current_company.sp_challan_and_consignment(params[:challan_id],params[:id])
    # @consignment = get_sp_consignment(params[:challan_id], params[:id])
    if @consignment.present?
      @consignment.delivered_at = Time.current
      @barcoded_items = @consignment.barcoded_items.map { |item| item.received = true; item }
      @lr_contents = @consignment.display_lr_contents
    else
      redirect_to procurement_challan_path(@challan.response, @challan)
    end
  end

  def challan_based_delivery_update
    @challan,@consignment = current_company.sp_challan_and_consignment(params[:challan_id],params[:id])
    type = 'delivery'
    if @consignment.present? && @consignment.record_pod_and_update_with_error_handling(params[:lr])
      flash[:notice] = "Successfully recorded #{type}."
      redirect_to list_lrs_procurement_challan_path(@challan.response, @challan)
    else
      @lr_contents = merge_lr_content_attrs(@consignment.display_lr_contents, params[:lr])
      render :action => "challan_based_record_delivery"
    end
  end

  #GET /consignments/:id/record_return
  def record_return
    @consignment.delivered_at = Time.current
    @consignment.vehicle_arrived_at_destination_at = Time.current if @consignment.is_full_load
    @barcoded_items = @consignment.barcoded_items.map { |item| item.received = true; item }
    @lr_contents = @consignment.display_lr_contents
    # render :action => record_return(@consignment)
  end

  def add_vehicle_details
     render_facebox_block
  end

  def update_vehicle_details
    if params[:lr][:driver1_id].present?
      if @consignment.update_attributes(:vehicle_number => params[:vehicle] , :driver1_id =>  params[:lr][:driver1_id] , :driver_mobile_number => params[:lr][:driver_mobile_number])
        redirect_to consignment_path(@consignment)
      else
        flash[:error] = "Vehicle details not updated ."
        redirect_to consignment_path(@consignment)
      end
    else
       flash[:error] = "Driver details can't be blank"
        redirect_to add_vehicle_details_consignment_path(@consignment)
      end
  end

  # POST /consignments/:id/delivery_update
  def delivery_update
    type = receipt_or_delivery(@consignment)
    params[:lr][:transport_order_extension_attributes][:id] = nil if params[:lr].present? && params[:lr][:transport_order_extension_attributes].present?
    if @consignment.record_pod_and_update_with_error_handling(params[:lr])
      flash[:notice] = "Successfully recorded #{type}."
      task = params[:sub_task].present? ? Ct::SubTask.find_by_id(params[:sub_task]) : Ct::Task.find_by_id(params[:task])
      if task.present? && task.is_a?(Ct::Task)
        task.close! if task.autoclose?
        redirect_to ct_dashboard_path
      else
        redirect_to consignment_path(@consignment)
      end
    else
      @lr_contents = merge_lr_content_attrs(@consignment.display_lr_contents, params[:lr])
      render :action => "record_#{type}"
    end
  end

  #POST /consignments/:id/return_update
  def return_update
    type = receipt_or_delivery(@consignment)
    if @consignment.record_return_and_update_with_error_handling(params[:lr])
      flash[:notice] = "Successfully recorded return."
      redirect_to consignment_path(@consignment)
    else
      @lr_contents = merge_lr_content_attrs(@consignment.display_lr_contents, params[:lr])
      render :action => "record_#{type}"
    end
  end

  # GET /consignments/:id/record_pickup
  def record_pickup
  end

  # POST /consignments/:id/pickup_update
  def pickup_update
    begin
      if @consignment.record_pickup_and_save(current_user, params[:lr])
        flash[:notice] = "Successfully recorded pickup."
        redirect_to consignment_path(@consignment)
      else
        render :action => 'record_pickup'
      end
    rescue Exception => e
      flash[:error] = e.to_s
      render :action => 'record_pickup'
    end
  end

  def pickup_attempt
    begin
      pickup_manifest = @consignment.active_pickup_manifest
      if pickup_manifest.present? && pickup_manifest.is_out_for_pickup?
        if pickup_manifest.record_pickup_attempt([@consignment], @consignment.consignor_address, current_user, false, {@consignment.id => params[:lr]})
          flash[:notice] = "Successfully recorded pickup attempt."
          redirect_to consignment_path(@consignment)
        else
          render :action => 'record_pickup'
        end
      elsif @consignment.record_pickup_attempt(current_user, params[:lr])
        flash[:notice] = "Successfully recorded pickup attempt."
        redirect_to consignment_path(@consignment)
      else
        render :action => 'record_pickup'
      end
    rescue Exception => e
      flash[:error] = e.to_s
      render :action => 'record_pickup'
    end
  end

  # def record_pickup2
  #   @lr_contents = @consignment.lr_contents.select { |s| !s.new_record? }
  # end

  # def pickup_update2
  #   if @consignment.record_pickup_and_save(current_user, params[:lr])
  #     flash[:notice] = "Successfully recorded pickup."
  #     redirect_to consignment_path(@consignment)
  #   else
  #     render :action => 'record_pickup2'
  #   end
  # end

  def record_pick_details
    @lr_contents = @consignment.lr_contents.select(&:require_location_level_pick?)
  end

  def pick_details_update
    if !@consignment.record_pickup?
      flash[:notice] = "Pick information already recorded"
      redirect_to consignment_path(@consignment)
    elsif @consignment.update_pick_details(params[:lr])
      flash[:notice] = "Successfully recorded pick information"
      redirect_to consignment_path(@consignment)
    else
      @lr_contents = @consignment.lr_contents.select(&:require_location_level_pick?)
      render :action => :record_pick_details
    end
  end

  def unpick
    if !@consignment.unpickable?
      flash[:error] = "Cannot unpick the consignment"
      redirect_to consignment_path(@consignment)
    elsif @consignment.undo_pick_details
      flash[:notice] = "Unpick successful"
      redirect_to consignment_path(@consignment)
    else
      @messages = @consignment.all_message_details_for(current_company)
      render :action => :show
    end
  end

  def edit_hold_status
    hold_types = CategoryCode.code_names_for_reference1(HOLD, current_company.id, 'Yes')
    hold_types = if @consignment.unconfirmed?
      hold_types & [ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_MATERIAL, ConsignmentHold::HOLD_ON_DACC, ConsignmentHold::COD_HOLD, ConsignmentHold::TO_PAY_HOLD]
    elsif @consignment.dispatched?
      hold_types - [ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_MATERIAL]
    else
      hold_types
    end
    @hold_types = hold_types - @consignment.consignment_holds.map(&:hold_type)
    @hold = @consignment.consignment_holds.new(hold_type: @hold_types.try(:first))
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def remove_hold_status
    @holds = @consignment.consignment_holds
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update_hold_status
    begin
      @consignment.hold_status_updatation(params)
    rescue Exception => e
      flash[:error] = "#{e.to_s}"                
    end
    if flash.now[:error].present?
      redirect_to action: 'remove_hold_status'
    else
      redirect_to consignment_path(get_accessible_consignment(@consignment.id))
    end
  end

  def feedback_details
    @consignment = @consignment.master_lr
    @check_list_response_header = @consignment.delivery_feedback_response
    @check_list_header = @check_list_response_header.try(:check_list_header)
    @list_details =  @check_list_header.check_list_header_details.where(status:'Active')  if @check_list_header.present?
    render_facebox_block
   end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]

    if params[:q].present?
      q = params[:q].dup
      regex = /\[\s*location\s*:\s*(\S+)\s*\]/
      current_location_match_data = q.match(regex) # format [location: string]
      q.sub!(regex, '')
      q = "location:#{current_location_match_data[1]} #{q}" if current_location_match_data
      if shipper?
=begin
        query = "consignor:#{current_company.id} #{params[:q]}"
        search = ActsAsXapian::Search.new([Lr], query, :limit => 100)
        consignments = search.results.collect { |result| result[:model] }
        query = "consignee:#{current_company.id} #{params[:q]}"
        search = ActsAsXapian::Search.new([Lr], query, :limit => 100)
        consignments = (consignments + search.results.collect { |result| result[:model] }).uniq
=end
        query = "reference1:N AND (customer:#{current_company.id} OR sender:#{current_company.id} OR recipient:#{current_company.id}) #{q}"
        search = ActsAsXapian::Search.new([Lr], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
        consignments = search.results.collect { |result| result[:model] }
      else
        query = "(service_provider:#{current_company.id} OR mediator:#{current_company.id})" + 
                  current_user.add_data_security_to_lr_search + 
                  " AND (#{q})"
        search = ActsAsXapian::Search.new([Lr], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
        consignments = search.results.collect { |result| result[:model] }
      end
      #if shipper?
      #  consignments = filter_consignments(consignments)
      #end
    end
    consignments = consignments.present? ? consignments : []
    @consignments = consignments.reject { |c| c.nil? }.sort { |x, y| y.created_at <=> x.created_at }.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    view = (@from == DELIVERIES) ? 'deliveries' : 'index'
    render :action => view
  end

  def attach_doc
    @attachment = @consignment.attachments.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def doc_update
    if @consignment.attachments.create(params[:attachment])
      flash[:notice] = "Successfully attached document."
    else
      flash[:error] = "Sorry, could not attach document, please try again."
    end
    redirect_to consignment_path(@consignment)
  end

  def compute_charge
    @consignment = JSON.parse(params[:lr])
    @consgignment.total_charge = @consignment.rate
  end

  def new_facility_pair
    @facility_pair = @consignment.facility_pair ||
                     FacilityPair.new(:origin_coordinate_id      => @consignment.serving_facility_at_origin.try(:coordinate).try(:id),
                                      :destination_coordinate_id => @consignment.serving_facility_at_destination.try(:coordinate).try(:id),
                                      :service_provider_id       => @consignment.service_provider_id)
    @type = params[:type]
  end

  def create_facility_pair
    @facility_pair = @consignment.facility_pair || FacilityPair.new
    @type = params[:type]
    is_booking = true if @type == 'booking'
    if @facility_pair.update_attributes(params[:facility_pair]) && 
      #@consignment.update_attribute(:total_charge, @consignment.rate) # We will have to calculate total_charge again.
      if SidekiqWorker.is_worker_active?(ComputeRateOfflineWorker)
        Rails.logger.info("consignments-controller---ComputeRateOfflineWorker---")
        ComputeRateOfflineWorker.perform_async(@consignment.id)
        Rails.logger.info("consignments-controller---compute_rate_offline---")
      else
        @consignment.send_later(:compute_rate_offline)
      end
      redirect_to new_consignment_path(booking_and_form_type_hash(is_booking))
    else
      render :action => "new_facility_pair"
    end
  end

  def print
    if @consignment.canceled?
      flash[:error] = "Consignment is canceled"
      redirect_to consignment_path(@consignment)
    elsif !@consignment.extn_can_print
       flash[:error] = "Unable to print consignment"
       redirect_to consignment_path(@consignment)
    else
       begin
         TransportOrder.transaction do
            outsourced_lr = @consignment.outsourced_lr.presence
            @consignment = outsourced_lr if outsourced_lr.is_a?(Lr)
            @consignment.generate_barcode
            @consignment.increment_print_count!
            print_template_name = @consignment.print_template(current_company)
            render_print(print_template_name, @consignment.print_xml, [@consignment.original_shipper_id, @consignment.shipper_id, @consignment.service_provider_id].compact, @consignment.provided_service_name)
          end
        rescue Exception => e
            err_msg = e.to_s.include?("data is not valid")? "Consignment No is not valid" : e.to_s
            flash[:error] = err_msg
            redirect_to :back
        end
    end
  end

  def ugc_notice_print
    if @consignment.canceled?
      flash[:error] = "Consignment is canceled"
      redirect_to consignment_path(@consignment)
    else
      begin
         TransportOrder.transaction do
            print_template_name = @consignment.ugc_notice_print_template(current_company)
            render_print(print_template_name, @consignment.ugc_notice_print_xml, [@consignment.original_shipper_id, @consignment.shipper_id, @consignment.service_provider_id].compact, @consignment.provided_service_name)
          end
        rescue Exception => e
            err_msg = e.to_s.include?("data is not valid")? "Consignment No is not valid" : e.to_s
            flash[:error] = err_msg
            redirect_to :back
        end
    end
  end

  def print_pods
    if @consignment.canceled?
      flash[:error] = "Consignment is canceled"
      redirect_to consignment_path(@consignment)
    else
      TransportOrder.transaction do
        @consignment.generate_barcode 
        print_template_name = "internal_lr_pod_print"
        render_print(print_template_name, @consignment.print_pod_xml, [@consignment.service_provider_id].compact, @consignment.provided_service_name)
      end
    end
  end

  def print_picklist
    print_template_name = @consignment.print_picklist_template(current_company)
    render_print(print_template_name, @consignment.picklist_xml, [@consignment.service_provider_id].compact)
  end

  def print_labels
    if @consignment.canceled?
      flash[:error] = "Canceled Consignment"
      redirect_to consignment_path(@consignment)
    else
      begin
        TransportOrder.transaction do
          outsourced_lr = @consignment.outsourced_lr.presence
          @consignment = outsourced_lr if outsourced_lr.is_a?(Lr)
          @consignment.generate_barcode
          @consignment.generate_barcode_for_labels
          @consignment.increment_package_print_count!
          print_template_name = @consignment.print_labels_template(current_company)
          print_format_name = params[:lr][:print_format_name] if params[:lr].present?
          render_print(print_template_name, @consignment.labels_xml, [@consignment.original_shipper_id, @consignment.shipper_id, @consignment.service_provider_id].compact, nil, Date.current, print_format_name)
          @consignment.create_general_event({:reported_by => current_user.try(:name),
                                            :event_location => current_user.try(:facility).try(:full_name),
                                            :event_location_facility_id => current_user.try(:facility).try(:id),
                                            description: "Package Labels Printed"})
        end
      rescue Exception => e
        err_msg = e.to_s.include?("data is not valid")? "Consignment No is not valid" : e.to_s
        flash[:error] = err_msg
        redirect_to :back
      end
    end
  end

  def print_partial_package_labels
    begin
      TransportOrder.transaction do
        outsourced_lr = @consignment.outsourced_lr.presence
        @consignment = outsourced_lr if outsourced_lr.is_a?(Lr)
        @consignment.generate_barcode_for_labels
        print_template_name = @consignment.print_labels_template(current_company)
        print_format_name = params[:lr][:print_format_name] if params[:lr].present?
        render_print(print_template_name, @consignment.labels_xml(params[:packages].presence), [@consignment.original_shipper_id, @consignment.shipper_id, @consignment.service_provider_id].compact, nil, Date.current, print_format_name)
        @consignment.create_general_event({:reported_by => current_user.try(:name),
                                          :event_location => current_user.try(:facility).try(:full_name),
                                          :event_location_facility_id => current_user.try(:facility).try(:id),
                                          description: "Partial Package Labels Printed"})
      end
    rescue Exception => e
        flash[:error] = e.to_s
        redirect_to get_package_items_consignment_path(@consignment)
    end
  end

  def print_master_package_labels
    if @consignment.canceled?
      flash[:error] = "Canceled Consignment"
      redirect_to consignment_path(@consignment)
    else
    TransportOrder.transaction do
      outsourced_lr = @consignment.outsourced_lr.presence
      @consignment = outsourced_lr if outsourced_lr.is_a?(Lr)
      @consignment.generate_barcode
      @consignment.generate_barcode_for_master_pack_labels
      print_template_name = @consignment.print_masterpack_labels_template(current_company)
      render_print(print_template_name, @consignment.master_package_labels_xml, [@consignment.service_provider_id].compact)
      @consignment.create_general_event({:reported_by => current_user.try(:name),
                                        :event_location => current_user.try(:facility).try(:full_name),
                                        :event_location_facility_id => current_user.try(:facility).try(:id),
                                        description: "Master Package Labels Printed"})
    end
    end
  end

  def email_form
    @email_ids = @consignment.consignor_email
    @print_format_names = @consignment.lr_print_formats
    render_facebox_block
  end

  def email
    if !current_user.has_privilege?('email_lr')
      flash[:error] = "Permission Denied"
    else
      if params[:email_ids].present?
        print_format_name = params[:lr][:print_format_name] if params[:lr].present?
        email_ids = [params[:email_ids]].flatten
        TransportOrder.transaction do
          if SidekiqWorker.is_worker_active?(GeneratePdfSendMailConsignmentWorker)
            Rails.logger.info("consignment-controller---GeneratePdfSendMailConsignmentWorker---")
            GeneratePdfSendMailConsignmentWorker.perform_async(@consignment.id, email_ids, current_company.id, current_user.id, print_format_name)
          else
            Rails.logger.info("consignment-controller---delayed-job---")
            @consignment.delay.generate_pdf_and_send_email(email_ids, current_company, current_user, base_template=nil, print_format_name)
          end
        end
        flash[:notice] = "Job was successfully submitted to send email"
      else
        flash[:error] = "Please provide email id" 
      end
    end 
    redirect_to consignment_path(@consignment)
  end

  def cancel_form
    if @consignment.cancelable? || params[:type] == 'cancel_delivered_lr'
      @use_remote_form = params[:use_remote_form].present? && params[:use_remote_form] == 'false' ? false : true
      render_facebox_block      
    else
      flash[:notice] = "Sorry, this consignment can't be canceled."
      redirect_to_referer_or_default consignments_path
    end
  end

  def vehicle_left
    domain = @consignment&.service_provider
    manifest = @consignment&.manifests&.last
    equipment_id = manifest&.vehicle_number
    event_date_time = Time.current.strftime("%Y%m%d%H%M%S")
    gps_unit_id = manifest&.challan&.gps_device&.identifier
    gps_vendor_id = manifest&.challan&.gps_device&.service_provider&.code
    location_id = @consignment&.consignor_address_id

    params.merge!({ "TransmissionDetails"=> {"Shipment"=> { "Domain_Name"=>domain&.name, "Equipment"=> { "Equipment_Id"=>equipment_id }, "Events"=> { "Event"=> { "EventCode"=>"vehicle left", "EventDateTime"=>event_date_time } }, "GPSDetails"=> { "GPSUnitID"=>gps_unit_id, "GPSVendor"=>gps_vendor_id }, "Shipment_Id"=>manifest.number, "Stops"=> {"Stop"=> { "Location_Id"=>location_id } } } } })
 
    @scanning_audits = @consignment.try(:consignment_scanning_audits).preload(:user, :manifest, :facility)

    is_invalid = check_validations(params)

    if is_invalid.present?
      flash[:notice] = is_invalid
    else
      M360unifiedGpsIntegration.new(current_company).record_location(params)
      flash[:notice] = "Processing in vehicle left, please check after sometime"
    end

    redirect_to consignment_path(@consignment)
  end

  def check_validations(params)
    errors = []
    trip_no = params["TransmissionDetails"]["Shipment"]["Shipment_Id"]
    location_id = params["TransmissionDetails"]["Shipment"]["Stops"]["Stop"]["Location_Id"]
    event_code = params["TransmissionDetails"]["Shipment"]["Events"]["Event"]["EventCode"]
    equipment_id = params["TransmissionDetails"]["Shipment"]["Equipment"]["Equipment_Id"]
    gps_unit_id = params["TransmissionDetails"]["Shipment"]["GPSDetails"]["GPSUnitID"]
    gps_vendor = params["TransmissionDetails"]["Shipment"]["GPSDetails"]["GPSVendor"]

    if trip_no.present?
      manifest = Manifest.find_by_number(trip_no)

      if manifest.present?
         # validate location id
        errors << check_location_id_from_trip(manifest, location_id)

        # validate equipment id
        errors << check_equipment_id(manifest, equipment_id)

        # validate GPS unit id
        errors << check_gps_unit_id(manifest, gps_unit_id)

        # validate GPS vendor
        errors << check_gps_vendor(manifest, gps_vendor)

        # validate BA assigned or not
        errors << check_ba_assigned?(manifest)

        # validate vehicle assigned or not
        errors << check_vehicle_Assigned?(manifest)

        # validate if ready for pickupdate is greator or not with vehicle left event
        errors << check_pickup_date_from_trip(manifest, location_id)

        # validate lrs on trip
        if manifest.invalid_lr_present?
          manifest&.lrs&.each do |lr|
            Rails.logger.error("validate lrs on trip  #{lr&.inspect}")
            next if lr&.consignor_address_id != location_id&.to_i

            errors << check_validate_lrs(lr)
          end
        end

        # validate vehicle is already in active for another trip
        errors << check_already_active_vehicle(manifest)        
      else
        errors << "Shipment id not found"
      end
    else
      errors << "Shipment id is blank"
    end
    errors.compact.join(", ")
  end

  def check_gps_vendor(manifest, gps_vendor)
    "Entered wrong GpsVendor" unless gps_vendor == manifest&.challan&.gps_device&.service_provider&.code
  end

  def check_gps_unit_id(manifest, gps_unit_id)
    if gps_unit_id.present?
      "GPSUnitID doesn't matched with trip's challan" unless manifest&.challan&.gps_device&.identifier == gps_unit_id
    else
      "GPSUnitID is blank"
    end
  end

  def check_equipment_id(manifest, equipment_id)
    if equipment_id.present?
      "Equipment id doesn't matched with trip" unless manifest&.vehicle_number == equipment_id
    else
      "Equipment id is blank"
    end
  end

  def check_location_id_from_trip(manifest, location_id)
    if location_id.present?
      location_id = location_id.to_i
      lr = manifest.lrs.select{|lr| lr&.consignor_address_id == location_id || lr.consignee_address_id == location_id }
      "Location id doesn't matched with trip LR's" unless lr.present?
    else
      "Location id is blank"
    end
  end

  def check_ba_assigned?(manifest)
    "BA not assigned" unless manifest&.procurement_request.present? && manifest&.procurement_request&.booked_response.present?
  end

  def check_vehicle_Assigned?(manifest)
    "Vehicle not assigned" unless manifest&.challan.present? && manifest&.challan&.vehicle_id.present?
  end

  def check_pickup_date_from_trip(manifest, location_id)
    if location_id.present?
      location_id = location_id.to_i
      lrs = manifest.lrs.select{|lr| lr&.consignor_address_id == location_id || lr.consignee_address_id == location_id }
      lrs = lrs&.select{|lr| Time.now.to_date < lr&.ready_for_pickup_at&.to_date }
      "Vehicle left cannot be done before LR creation date" if lrs.present?
    else
      "Location Id is blank"
    end
  end

  def check_validate_lrs(lr)
    Rails.logger.error("inside check validate lr #{lr&.inspect}")
    errors = lr&.first_step_common_errors
    Rails.logger.error("inside errors  #{errors.inspect}")
    "Lr #{lr&.number} having errors: #{errors&.uniq&.join(", ")}" if errors.present?
  end

  def check_already_active_vehicle(manifest)
    challan = manifest&.challan
    if challan.present? && challan.is_a?(Challan)
      active_challans = challan&.active_challans_for_vehicle unless manifest&.outsourced_delivery? 

      if active_challans.present?
        requestable_numbers = active_challans&.map(&:procured_for)&.compact&.uniq.join(", ")
        "Already trip(s) active for vehicle: #{requestable_numbers}"
      end
    end   
  end

  def cancel
    respond_to do |format|
      if @consignment.deps_incidents.map(&:open?).any?
        flash[:error] = "Please close DEPS to cancel the LR."
        format.html { redirect_to params[:return_url].presence || consignment_path(@consignment) }
        format.js { js_redirect_to(request.referer || consignments_path) }
      elsif (params[:type] == 'cancel_delivered_lr' && @consignment.cancel_delivered(params[:lr])) || @consignment.cancel!(params[:lr])
        format.html { flash[:notice] = "Successfully cancelled the consignment."; redirect_to params[:return_url].presence || consignment_path(@consignment) }
        format.js 
      else
        flash[:error] = @consignment.errors.present? ? @consignment.errors.full_messages.join(",") : "Failed to cancel the consignment."
        format.html { redirect_to params[:return_url].presence || consignment_path(@consignment) }
        format.js { js_redirect_to(request.referer || consignments_path) }
      end
    end
  end

  def close_form
    if @consignment.closeable? || (@consignment.request_rto? && @consignment.child_lrs.present?)
      @use_remote_form = params[:use_remote_form].present? && params[:use_remote_form] == 'false' ? false : true
      render_facebox_block
    else
      flash[:notie] = "Sorry, this consignment can't be closed."
      redirect_to_referer_or_default consignments_path
    end
  end

  def close
    respond_to do |format|
      if params[:lr][:close_type] == "canceled" && @consignment.deps_incidents.map(&:open?).any?
        format.html { flash[:error] = "Please close DEPS to cancel the LR."; redirect_to consignment_path(@consignment) }
        format.js 
      elsif params[:lr][:close_type] == "canceled" && @consignment.can_close_consignment? && @consignment.cancel!(params[:lr].except(:close_type, :occurred_at))
        format.html { flash[:notice] = "Successfully cancelled the consignment."; redirect_to consignment_path(@consignment) }
        format.js
      elsif @consignment.can_close_consignment? && @consignment.close_with_error_handling(params[:lr])
        format.html { flash[:notice] = "Successfully closed the consignment."; redirect_to consignment_path(@consignment) }
        format.js 
      else
        params[:lr].to_a.map{|k,v| params[:lr].delete(k) if k == "occurred_at"}
        @consignment.attributes = params[:lr]
        flash[:error] = @consignment.errors.present? ? @consignment.errors.full_messages.join(",") : "Failed to close the consignment."
        format.html { render :close_form }
        format.js { js_redirect_to(request.referer || consignments_path) }
      end
    end
  end

  def request_rto_form
    render_facebox_block
  end

  def request_rto
    if @consignment.record_request_rto_with_error_handling(params[:lr], current_user)
      flash[:notice] = "Successfully submitted Request RTO"
      redirect_to consignment_path(@consignment)
    else
      flash[:error] = @consignment.errors[:base].to_a.safe_join_for_html("<br/>").presence || "Sorry, Unable to Request RTO."
      redirect_to_referer_or_default consignments_path
    end
  end

  def split_form
    @child_lrs = @consignment.child_lrs
    @child_lrs = @consignment.parent_lr.child_lrs if @child_lrs.blank? && @consignment.parent_lr.present? 
  end

  def split
    Lr.transaction do
      if @consignment.display_package_items.present? && !params["label"].nil?
        params["child_one"] = params["child_one"].keys.map{|_id| {_id => params["label"].values.select{|r| r}.first.values.first.count}}.first 
        params["label"].keys.sort.each { |k| params["label"][k] = params["label"].delete k }
      end
      begin
        if params["child_one"].present? && @consignment.can_split_consignment? && @consignment.split_and_create_child_lrs(params["child_one"], params["loc"], params["wt"], params["vol_wt"],params["label"], nil, current_user)
          flash[:notice] = 'Successfully split the LR'
        else 
          flash[:error] = 'Failed to split LR'
        end
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
      end
      redirect_to consignment_path(@consignment.id)
    end
  end

  def consolidate_split_lr_form
    @child_lrs = @consignment.child_lrs
  end

  def consolidate_draft_lr_form
    @draft_lrs = @consignment.consolidatable_draft_lrs
  end

  def consolidate_draft_lrs
    Lr.transaction do
      begin
        if params["draft_lrs"].present? && @consignment.consolidate_draft_lrs(params["draft_lrs"])
          flash[:notice] = 'Successfully Consolidated the LR'
        else 
          flash[:error] = 'Failed to Consolidate the Draft LRs'
        end
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
      end
     redirect_to consignment_path(@consignment.id)
   end
  end

  def consolidate
   Lr.transaction do
      begin
        if params["child_lrs"].present? && @consignment.consolidate_split_lrs(params["child_lrs"])
          flash[:notice] = 'Successfully Consolidated the LR'
        else 
          flash[:error] = 'Failed to Consolidate the Split LRs'
        end
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
      end
     redirect_to consignment_path(@consignment.id)
   end
  end

  def cancel_secondary_form
    if @consignment.can_cancel_secondary?
      render_facebox_block
    else
      flash[:notice] = "Sorry, cannot cancel outsourced consignment"
      redirect_to_referer_or_default consignments_path
    end
  end

  def cancel_secondary
    respond_to do |format|
      @reason_for_reject_additional_text = params[:reason_for_reject_additional_text]
      if @consignment.cancel_secondary(@reason_for_reject_additional_text, current_user.id)
        format.html { flash[:notice] = "Successfully cancelled outsourced consignment."; redirect_to consignment_path(@consignment) }
        format.js 
      else
        flash[:error] = "Failed to cancel outsourced consignment."
        format.html { redirect_to consignment_path(@consignment) }
        format.js { js_redirect_to(request.referer || consignments_path) }
      end
    end
  end

  def edit_service
    render_facebox_block
  end

  def edit_shipper
    @current_user
    render_facebox_block
  end

  def edit_consignment_type
    @current_user
    render_facebox_block
  end

  def edit_consignment_risk_at
    render_facebox_block
  end

  def update_shipper
    respond_to do |format|
      params[:lr][:extn_attrs] = nil
      gst_number = params["toe"]["gst_number"]
         params[:lr].delete(:shipper_name) if params[:lr][:shipper_name].present?
         description = "Shipper is changed from #{@consignment.shipper.name} to #{Company.find_by_id(params[:lr][:shipper_id]).try(:name)}"
      if (gst_number.blank? || TranstechHelper.valid_gst_number?(gst_number)) && @consignment.update_shipper(params, description)
        flash[:notice] = "Successfully updated shipper."
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      else
        if @consignment.errors.present?
          flash[:error] = @consignment.errors.full_messages.join(",")
        else
          flash[:error] = "Invalid GST Number." if gst_number.present? && !TranstechHelper.valid_gst_number?(gst_number)
          flash[:error] = "Failed to update the shipper." if gst_number.blank? || TranstechHelper.valid_gst_number?(gst_number)
        end
        format.html {render :action => :edit_shipper}
      end
    end
  end

   def update_consignment_type
    respond_to do |format|
      if params["toe"].present? && @consignment.create_or_update_transport_order_extension!(params["toe"])
        flash[:notice] = "Successfully updated Consignment Type."
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      else
        flash[:error] = "Failed to update the Consignment Type."
        format.html {render :action => :edit_shipper}
      end
    end
  end

  def update_consignment_risk_at
    respond_to do |format|
      description = "Consignment Risk changed from #{@consignment&.risk_at&.camelize.presence || "As Per Contract"} to  #{params["toe"]["risk_at"]&.camelize.presence || "As Per Contract"}"
      if params["toe"].present? && @consignment.create_or_update_transport_order_extension!(params["toe"])
        flash[:notice] = "Successfully updated Consignment Risk At."
        @consignment.create_general_event({:reported_by => current_user.try(:name),
                                          :event_location => current_user.try(:facility).try(:full_name),
                                          :event_location_facility_id => current_user.try(:facility).try(:id),
                                          description: description})
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      else
        flash[:error] = "Failed to update the Consignment Risk."
        format.html {render :action => :edit_consignment_risk_at}
      end
    end
  end

  def service_update
    respond_to do |format|
      [:provided_service_option_id, :truck_category_id].each { |k| params[:lr].delete(k) } if !current_user.has_privilege?(:can_edit_service_on_consignments)
      params[:lr].delete(:special_service_lines_attributes) if !current_user.has_privilege?(:can_edit_special_service_on_consignments)
      if @consignment.delivered? && !current_user.has_privilege?(:edit_consignment_after_delivery)
        flash[:error] = "This consignment is already delivered, service can not be modified."
        redirect_to consignment_path(@consignment)
      elsif @consignment.update_service(params[:lr])
        flash[:notice] = "Successfully reassigned service."
#        format.html { redirect_back_or_default consignment_path(@consignment) }
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      else
        flash[:error] = "Failed to reassign the service."
        format.html {render :action => :edit_service}
      end
    end
  end

  def edit_invoice
    render_facebox_block
  end

  def edit_ewaybill
    render_facebox_block
  end

  def remove_cod_form
    render_facebox_block
  end

  def edit_do_number
    render_facebox_block
  end

  def remove_cod
    if @consignment.remove_cod_and_update(params[:lr])
      flash[:notice] = "Successfully removed cod."
    else
      flash[:error] = "Unable to remove cod."
    end
      redirect_to consignment_path(@consignment)
  end

  def invoice_update
    respond_to do |format|
      #if @consignment.delivered?
      #elsif @consignment.update_attributes(params[:lr])
      if @consignment.update_attributes(params[:lr])
        flash[:notice] = "Successfully assigned invoice number."
        format.html { redirect_to consignment_path(get_accessible_consignment(@consignment.id)) }
        format.js { js_redirect_to(consignment_path(get_accessible_consignment(@consignment.id))) }
      else
        flash[:error] = "Failed to assign invoice number."
        format.html {render :action => :edit_invoice}
      end
    end
  end

  def invoice_update_in_ci
    respond_to do |format|
      unless request.get?
      begin
        @consignment.ci_updations(params[:lr], current_user)
        flash[:notice] = "Successfully assigned invoice and reference value(s). "
        if params[:from_confirm_lr] == "true"
         format.html { redirect_to confirm_lr_form_new_consignment_path(@consignment) }
        else
        format.html { redirect_to consignment_path(get_accessible_consignment(@consignment.id)) }
        format.js { js_redirect_to(consignment_path(get_accessible_consignment(@consignment.id))) }
        end
      rescue Exception => e
        @consignment.consignment_invoice = []
        ci_attrs = params[:lr].except(:ref1, :ref2)
        ci_attrs.each do |ci_k, ci_v|
          ci_v.each do |k, v|
            delivery_order_number = ci_k.include?(Lr::DELIVERY_ORDER_DUMMY_NUMBER_TEXT) || ci_k.include?(Lr::DELIVERY_ORDER_NEW_NUMBER_TEXT)  ? nil : ci_k
            added_by = ci_k.include?(Lr::DELIVERY_ORDER_NEW_NUMBER_TEXT) ? "manual" : v["added_by"]
            ci = @consignment.consignment_invoice.build(v.merge(:delivery_order_number => delivery_order_number))
          end
        end
        flash[:error] = e.to_s
        format.html {render :action => :edit_invoice}
      end
    else
      format.html {render :action => :edit_invoice}
    end
    end
  end

  def do_number_update_in_ci
    respond_to do |format|
      unless request.get?
        if @consignment.ci_updation_for_do_number(params[:lr])
          flash[:notice] = "Successfully assigned delivery order number(s)."
          format.html { redirect_to consignment_path(get_accessible_consignment(@consignment.id)) }
          format.js { js_redirect_to(consignment_path(get_accessible_consignment(@consignment.id))) }
        else
          flash[:error] = "Delivery order number is already taken/ Delivery order number(s) can't be blank."
          format.html {render :action => :edit_do_number}
        end
      else
        format.html {render :action => :edit_do_number}
      end
    end
  end

  def update_service_lane
    if @consignment.assign_service_lane
      flash[:notice] = "Service lane assigned."
      redirect_to consignment_path(@consignment)
    else
      flash[:error] = "Unable to assign service lane."
      redirect_to consignment_path(@consignment)
    end
  end

  def edit_eta
    get_eta_modified_event
    render_facebox_block
  end

  def update_eta
    if !@consignment.delivered?
      if @consignment.update_eta_attributes(params[:lr])
        flash[:notice] = "Successfully changed ETA."
        redirect_to consignment_path(@consignment, :tab => @from)
      else
        get_eta_modified_event
        render :action => 'edit_eta'
      end
    else
      flash[:notice] = "Sorry, you can not edit ETA after delivery."
      redirect_to consignment_path(@consignment, :tab => @from)
    end
  end

  def edit_pickup
    render_facebox_block
  end

  def update_pickup
    new_ready_for_pickup_at = params[:lr].try(:[], :ready_for_pickup_at)
    if @consignment.update_ready_for_pickup_at(new_ready_for_pickup_at)
      flash[:notice] = "Successfully updated the Ready For Pickup Date"
      redirect_to consignment_path(@consignment)
    else
      flash[:error] = "Cannot update the Ready For Pickup Date"
    end
  end

  def edit_payment_mode
    render_facebox_block
  end

  def update_payment_mode
    if params[:lr].present?
      _payment_mode = params[:lr][:payment_mode]
      _reason_code = params[:lr][:consignment_edit_reason_type] 
      _reason_notes = params[:lr][:reason_notes]
    end
    unless _payment_mode.present? && TransportOrder::PAYMENT_MODE.include?(_payment_mode)
      flash[:error] = "Unknown Payment Mode"
      redirect_to consignment_path(@consignment)
      return
    end
    if @consignment.present? && @consignment.change_payment_mode(_payment_mode, _reason_code, _reason_notes,current_user)
      flash[:notice] = "Successfully updated Payment Mode. It may take few minutes to update charges"
    else
      flash[:error] = @consignment.errors.present? ? @consignment.errors.full_messages.join(",") : "Cannot update Payment Mode"
    end
    redirect_to consignment_path(@consignment)
  end

  def edit_delivery_or_dispatch_date
    render_facebox_block
  end

  def update_delivery_or_dispatch_date
    date_type = params[:change_type].try(:keys).try(:first)
    begin
      if date_type == 'delivery'
        @consignment.skip_dispatch_date_validation = params[:lr][:skip_dispatch_date_validation]
        if @consignment.update_delivery_date(params[:lr][:delivered_at])
          flash[:notice] = "Successfully updated delivery date"
        else
          flash[:error] = @consignment.errors.messages[:base].join(', ') if @consignment.errors.present?
          flash[:error] = "Unable to update date: Invalid date, Future date or same date cannot be given" unless @consignment.errors.present?
        end
      elsif date_type == 'dispatch' && @consignment.update_dispatch_date(params[:lr][:dispatch_date])
        flash[:notice] = "Successfully updated dispatch date"
      else
        flash[:error] = "Unable to update date: Invalid date, Future date or same date cannot be given"
      end
    end
    redirect_to consignment_path(@consignment)
  end

  def edit_delay_reason
    render_facebox_block
  end

  def update_delay_reason
    if @consignment.update_delivery_delay_reason(params[:lr][:reason_for_delay_code_id])
      flash[:notice] = "Successfully update delivery delay reason"
    else
      flash[:error] = "Unable to update"
    end
    redirect_to consignment_path(@consignment)
  end

  def remove_last_mile_child_lr
    if @consignment.requestable.remove_last_mile_child_lr!("manual")
      flash[:notice] = "Successfully closed last mile child LR"
    else
      flash[:error] = "Unable to close"
    end
    redirect_to consignment_path(@consignment.requestable)
  end

  def delete_content
    @lr_content = @consignment.lr_contents.find(params[:lr_content_id])
    lr_cont_size = @consignment.lr_contents.count
    respond_to do |format|
      if lr_cont_size > 1 && @lr_content.destroy
        format.html { redirect_to edit_consignment_description_consignment_path(@consignment) }
        format.js
      else
        flash[:error] = "Failed to delete consignment content."
        format.html { redirect_to edit_consignment_description_consignment_path(@consignment) }
        format.js { js_redirect_to(edit_consignment_description_consignment_path(@consignment)) }
      end
    end
  end

  def edit_barcoded_items
    get_barcoded_items
  end

  def update_barcoded_items
    if params[:lr].present?
      # @consignment.seal_number = params[:lr][:seal_number] # moving seal to VHC
      if @consignment.update_barcoded_items(params[:lr][:barcoded_items_attributes])
        flash[:notice] = "Successfully added barcode items."
        redirect_to consignment_path(@consignment)
      else
        get_barcoded_items
        render :action => 'edit_barcoded_items'
      end
    else
      get_barcoded_items
      render :action => 'edit_barcoded_items'
    end
  end

  def delete_barcoded_item
    @item = @consignment.barcoded_items.find(params[:barcoded_item_id])
    respond_to do |format|
      if @item.destroy
        format.html { redirect_to edit_barcoded_items_consignment_path(@consignment) }
        format.js
      else
        flash[:error] = "Failed to delete barcode item."
        format.html { redirect_to edit_barcoded_items_consignment_path(@consignment) }
        format.js { js_redirect_to(edit_barcoded_items_consignment_path(@consignment)) }
      end
    end
  end

  def get_package_items
    @package_items = @consignment.display_package_items
  end

  def get_package_label_print_layout
    companies = [@consignment.original_shipper_id, @consignment.shipper_id, @consignment.service_provider_id].compact
    print_template_name = @consignment.print_labels_template(current_company)
    @print_format_names = @consignment.package_label_print_formats
    render_facebox_block
  end

  def add_package_item
    @rem_lr_contents_unit_wise = @consignment.display_lr_contents.map{|lc| (lc.no_of_packages - lc.package_items.size).times.map{|i|lc}}.flatten
    @package_item = @rem_lr_contents_unit_wise.first.package_items.new if @rem_lr_contents_unit_wise.present?
    render_facebox_block
  end

  def create_package_item
    @package_item = PackageItem.new(params[:lr][:package_items])
    if @package_item.save
      flash[:success] = "Successfully added package label."
      redirect_to get_package_items_consignment_path(@consignment)
    else
      flash[:error] = @package_item.errors.full_messages.present? ? @package_item.errors.full_messages.safe_join_for_html("<br/>") : "Unable to add package item."
      render :action => 'add_package_item'
    end
  end

  def add_multiple_package_items
    render_facebox_block
  end

  def create_multiple_package_items
    if @consignment.create_bulk_package_items(params[:lr])
      flash[:success] = "Successfully added bulk package label."
      redirect_to get_package_items_consignment_path(@consignment)
    else
      flash[:error] = "Unable to add bulk package item."
      render :action => 'add_multiple_package_items'
    end
  end

  def delete_package_item
    @item = @consignment.display_package_items.detect{|_pi| _pi.id.to_s == params[:pacakage_item_id]}
    respond_to do |format|
      if @item.destroy
        flash[:success] = "Successfully deleted package label."
        format.html { redirect_to get_package_items_consignment_path(@consignment) }
        format.js
      else
        flash[:error] = "Failed to delete package label."
        format.html { redirect_to get_package_items_consignment_path(@consignment) }
        format.js { js_redirect_to(get_package_items_consignment_path(@consignment)) }
      end
    end
  end

  def delete_all_package_items
     @items = @consignment.display_package_items
     respond_to do |format|
      if @items.map(&:destroy)
        flash[:success] = "Successfully deleted all package labels."
        format.html { redirect_to get_package_items_consignment_path(@consignment) }
        format.js
      else
        flash[:error] = "Failed to delete all package labels."
        format.html { redirect_to get_package_items_consignment_path(@consignment) }
        format.js { js_redirect_to(get_package_items_consignment_path(@consignment)) }
      end
    end
  end
  #Time being method. Later it'll be enhanced
  def nullify_master_package_labels_for_all_package_items
    @consignment =  @consignment.outsourced_lr? ? @consignment.outsourced_from_lr : @consignment
    @items = @consignment.package_items.update_all(master_package_label: nil)
    flash[:success] = "Successfully deleted all master package labels."
    @consignment.events.create!(:creator_id => current_user.id,
                          :event_type => Event::GENERAL,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(@consignment.class.name, Event::GENERAL).try(:id),
                          :occurred_at => Time.current,
                          :description => "Master package labels removed"
                          )
    redirect_to get_package_items_consignment_path(@consignment)
  end

  def new_from_manifest
    @manifest = current_company.manifests.find(params[:manifest_id])
    if @manifest.present? && @manifest.allow_lr_creation?
      @consignment = @manifest.build_consignment_for_static_route
    else
      flash[:error] = "Please choose a valid manifest"
      redirect_to_referer_or_default(manifests_path)
    end
  end

  def create_from_manifest
    begin
      @manifest = current_company.manifests.find(params[:manifest_id])
      params[:lr][:belongs_to_generic_trip] = @manifest.is_generic_trip?
      if @manifest.present? && @manifest.allow_lr_creation?
        [:service_provider_id, :consignor_address_name, :consignee_address_name].each{|k| params[:lr].delete(k) }
        @consignment = current_company.lrs.build(params[:lr])
        repeated_inv = @consignment.consignment_invoice.map(&:invoice_number).count_by{ |e| e }.select { |k, v| v > 1 }.keys
        Manifest.transaction do
          if repeated_inv.blank? && @consignment.is_org_dest_city_state_validate?(params) && @consignment.create_and_add_to_manifest!(@manifest, params[:lr_dispatch_date])
            slot,date = params[:delivery_appointment].present? && params[:delivery_appointment][:slot].split(',')
            @consignment.update_delivery_slot!({appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i}) if params[:delivery_appointment].present? && date.present? && slot.present?
            @consignment.update_invoice_number!
            @consignment.create_or_update_transport_order_extension!(params[:toe])
            check_box_based_lr_unload
            flash[:notice] = create_safe_text_with_link("Successfully created consignment", @consignment.try(:reload).try(:number), consignment_path(@consignment))
            redirect_to @manifest.reload.allow_lr_creation? ? new_from_manifest_consignments_path(manifest_id: @manifest.id) : manifest_path(@manifest)
          else
            flash[:error] = "Please select City State from Auto-suggestion" unless @consignment.is_org_dest_city_state_validate?(params)
            flash[:error] = "Duplicate Invoice Number entered - #{repeated_inv}" if @consignment.is_org_dest_city_state_validate?(params) && repeated_inv.present?
            #flushing out all default values set by before create/save
            @consignment.attributes = current_company.lrs.build(params[:lr]).attributes
            render :action => 'new_from_manifest'
          end
        end
      else
        flash[:error] = "Please choose a valid manifest"
        redirect_to @manifest.present? ? manifest_path(@manifest) : manifests_path
      end
    rescue Exception => e
      flash[:error] = e.to_s
      @error = e.to_s
      @consignment= current_company.lrs.build(params[:lr])
      render :action => 'new_from_manifest'
    end
  end

  def track_shipment
    @body_id = 'body-logged-out' if !logged_in?
    @selected_nav_link = "tracking"
    @company_id = params[:company_id]
    company_ids = params[:company_id].to_s.split(",").map(&:strip).select(&:present?).map(&:to_i)
    numbers = params[:tracking_code].to_s.split(",").map(&:strip).select(&:present?).map(&:to_s)
    
    if numbers.length > 5
      flash.now[:notice] = "search upto 5 numbers only"
      render :action => 'track_shipment'
    else
      if params[:th].present?
        @consignments =  [Lr.where(tracking_hash: params[:th]).last]
        @logo_for_company = @consignment.try(:service_provider)
      else
        if company_ids.length > 1
          consignments = []
          ServiceProvider.where(id: company_ids).each do |sp|
            _consignments = sp.find_tracking_consignment_with_invoice(numbers, params[:search_text_field] == "in_selected") if numbers.present?
            consignments += _consignments unless _consignments.blank?
          end
          consignments = consignments.flatten.compact.sort_by(&:created_at).reverse if consignments.length > 1
          @logo_for_company = ServiceProvider.find_by_id(consignments.first.service_provider_id) if consignments.present?
          @consignments = consignments.uniq
        else
          service_provider = ServiceProvider.find_by_id(@company_id) if @company_id.present?
          service_provider = current_company if service_provider.blank? && logged_in? && current_company.is_a?(ServiceProvider)
          @logo_for_company = service_provider if !logged_in? && service_provider.present?
          
          @consignments = service_provider.find_tracking_consignment_with_invoice(numbers, params[:search_text_field] == "in_selected") if service_provider.present? && numbers.present?
        end
      end
      if @consignments.present? && @consignments.length == 1
        @consignment = @consignments.first
        render :action => 'track_show'
      elsif @consignments.present?
        @consignments = @consignments.map(&:master_lr).flatten.compact.uniq
        render :action => 'track_show_multiple'
      else
        flash.now[:notice] = "No such shipment found." if numbers.present?
        render :action => 'track_shipment'
      end
    end
  end

  def refresh_permits_list
    respond_to do |format|
      format.js
    end
  end

  def refresh_consignee_facilities_list
    respond_to do |format|
      format.js
    end
  end

  def refresh_consignor_facilities_list
    respond_to do |format|
      format.js
    end
  end

  def fetch_facility_data
    @facility = Facility.find(params[:facility_id])
    @selector = params[:selector]
    primary_customer_ids = current_company.primary_customer_ids
    @data_attrs = @facility.autocomplete_data(primary_customer_ids.include?(@facility.company_id)).map { |k,v| ["data-#{k}", v] }
    respond_to do |format|
      format.js
    end
  end

  # The name 'refresh_vehicles_list' is a misnomer. It refreshes vehicles as well as data
  # attributes on required fields
  def refresh_vehicles_list
    primary_service_provider_id = params[:primary_service_provider_id]
    service_provider_id = params[:service_provider_id]
    consignor_company_id = params[:consignor_company_id]
    consignee_company_id = params[:consignee_company_id]
    consignor_facility_id = params[:consignor_facility_id]
    consignee_facility_id = params[:consignee_facility_id]
    payment_mode = params[:payment_mode]

    primary_service_provider = ServiceProvider.find_by_id(primary_service_provider_id) if primary_service_provider_id.to_s != service_provider_id.to_s
    shipper_id = if payment_mode == Lr::PREPAID || payment_mode == Lr::TO_BILL
                  consignor_company_id
                 elsif payment_mode == Lr::TO_PAY
                  consignee_company_id
                 else
                   consignor_company_id || consignee_company_id
                 end

    shipper = Company.find(shipper_id) if shipper_id.present?
    @truck_list = if shipper.respond_to?(:subscribed_truck_categories)
                    shipper.subscribed_truck_categories
                  elsif shipper.respond_to?(:serviced_truck_categories)
                    shipper.serviced_truck_categories
                  end
    is_service_provider_list_enable = true
    if params["shipper_id"].present?             
      @shipper_subscribed_truck_list = Company.find(params["shipper_id"]).truck_categories
      if @truck_list.present? && @shipper_subscribed_truck_list.present?
        shipper_truck_ids = @shipper_subscribed_truck_list.pluck(:truck_category_id)
        common_truck_id = shipper_truck_ids & @truck_list.pluck(:truck_category_id)
        if common_truck_id.blank?
          is_service_provider_list_enable = false 
        else
          @truck_list = @truck_list.where(truck_category_id: common_truck_id)
        end
      else
         @truck_list = @shipper_subscribed_truck_list
      end
    end

    if is_service_provider_list_enable == false
     @truck_list = []
    else 
     @truck_list = @truck_list.presence || current_company.serviced_truck_categories
    end
    @shipper_facility = if shipper.present? && consignor_facility_id.present? && consignee_facility_id.present?
                          shipper.facilities.find_by_id(consignor_facility_id) || shipper.facilities.find_by_id(consignee_facility_id)
                        end

    respond_to do |format|
      format.js
    end
  end

  # The name 'refresh_service_list' is a misnomer. It refreshes services as well as data
  # attributes on required fields
  def refresh_service_list
    if current_user.employed_by.is_a?(ServiceProvider)
      #Service Provider Subscribed List
      is_out_sourced  = params[:form_type].present? && ["turbo_outsourced", "turbo_outsourced_manual"].include?(params[:form_type])
      service_provider_list =  current_user.get_common_list_for_shipper_configuration(true, nil, is_out_sourced ? "outsourced" : "insourced", params[:form_type] == "record_internal" ? ProvidedService::BOTH_SIDE : ProvidedService::SELL_SIDE )
      #Shipper Subscribed List
      if params["shipper_id"].present? && service_provider_list.present?
        shipper = Company.find_by_id(params["shipper_id"])
        shipper_psos = shipper&.associated_service_options.presence || []
        shipper_subscribed_option_ids = shipper_psos.reject(&:is_disabled?).map(&:service_option_id)
        
        #Common List
        common_list = service_provider_list.select { |pso| shipper_subscribed_option_ids.include?(pso[3]) }
      end
      @service_list = common_list.blank? ? service_provider_list : common_list
      @service_list = @service_list.collect{|item| [item[0],item[1],item[2]]}

    end
  end

  # Algo taken from: LrsController#get_procurement_info
  def edit_secondary_service_provider
    @procurement_request = @consignment.get_or_build_procurement(current_user, create_responses=false)
    @procurement_request.change_status
    @procurement_request.save!
    @cancel_link = new_consignment_path(booking_and_form_type_hash(@consignment.is_booking?))
  end

  # Algo taken from: LrsController#update_secondary
  def update_secondary_service_provider
    lr_params = params[:lr]
    if lr_params.present? && lr_params[:secondary_service_provider_id].present?
      if @consignment.create_secondary(lr_params[:secondary_service_provider_id], lr_params[:secondary_lr_number].try(:strip), lr_params[:should_generate_lr_number], current_company)
        flash[:notice] = create_safe_text_with_link("Successfully updated consignment", @consignment.number, consignment_path(@consignment))
        redirect_to new_consignment_path(booking_and_form_type_hash(@consignment.is_booking?))
      else
        flash[:notice] = @consignment.errors.full_messages.join(",").presence || "Invalid tracking# #{lr_params[:secondary_lr_number]}"
        redirect_to edit_secondary_service_provider_consignment_path(@consignment, booking_and_form_type_hash(@consignment.is_booking?))
      end
    else
      flash[:error] = "Please select a service provider"
      redirect_to edit_secondary_service_provider_consignment_path(@consignment)
    end
  end

  def package_labels
    @consignment = current_user.find_deliverable_consignment_by_number(params[:consignment_number].strip)  if params[:consignment_number].present?
  end

  def bulk_record_transit_update_criteria
    @facility_list = current_user.facility_list
    @service_providers = current_company.self_and_vendor_list_without_shipx_customer
  end

  def bulk_record_transit_update_values
    error = nil
    if !check_params(params[:lr])
      error = "All the fields are mandatory."
    elsif (current_company_id.to_s == params[:lr][:service_provider_id]) && ProvidedServiceOption.find(params[:lr][:service_id]).provided_service.outsourced?
      error = "Please select non outsourced service."
    else
      @consignments = current_user.transit_event_recordable_consignments(50, params[:lr][:service_provider_id], params[:lr][:pickup_branch_id], params[:lr][:service_id], params[:lr][:last_updated], current_company_id)
      error = "No consignments found for the criteria." if @consignments.blank?        
    end
    if error.present?
      flash[:notice] = error
      redirect_to bulk_record_transit_update_criteria_consignments_path
    end
  end

  def check_params(attrs)
    attrs.present? && attrs[:service_provider_id].present? && attrs[:pickup_branch_id].present? && attrs[:service_id].present? && attrs[:last_updated].present?
  end

  def bulk_record_transit_update
    if params[:consignments].present?
      unless params[:consignments][:selected].blank?
        total_selected = params[:consignments][:selected].to_h.count
        success_recd_deli_count = 0
        fail_recd_deli_count = 0
        params[:consignments][:selected].each do |key, value|
        success = false
        selected_event = value['event_name']
          @consignment = TransportOrder.find_by_id(key)
          if @consignment.present?
            attrs = { "event_master_record_id"=>EventMasterRecord.find_by_entity_type_and_name(@consignment.class.name, selected_event).try(:id),
                      "location_type"=>"city",
                      "event_location"=> value[:location],
                      "occurred_at"=> value[:event_date] + " " + value[:event_time]}
            success = @consignment.events.build(attrs).save
          end
          success ? success_recd_deli_count += 1 : fail_recd_deli_count += 1
        end
        flash[:notice] = "Recorded transit event for #{success_recd_deli_count} consignments out of #{total_selected} selected."
        redirect_to bulk_record_transit_update_criteria_consignments_path
      end
    else
      flash[:notice] = "Please select atleast 1 consignment to record transit update."
      redirect_to bulk_record_transit_update_criteria_consignments_path
    end
  end

#START######################
  def bulk_add_consignment_criteria
    @facility_list = current_user.facility_list
    @service_providers = current_company.self_and_vendor_list
  end

  def bulk_add_consignment_values
    if params[:lr].present?
      # @consignments = current_user.addable_draft_consignments(params[:lr][:pickup_branch_id], params[:lr][:service_id], params[:lr][:ready_for_pickup])
      @consignments = Lr.find(:all, :order => "id desc", :limit => 5)
      if @consignments.blank?
        flash[:notice] = "No consignments found for the criteria."
        redirect_to bulk_add_consignment_criteria_consignments_path
      end
    else
      flash[:notice] = "Invalid entry"
      redirect_to dashboard_path
    end
  end

  def bulk_add_consignment
    unless params[:consignments][:selected].blank?
      ##Logic goes here!
    end
  end
#END##############################

  def bulk_add_invoice_criteria
    @facility_list = current_user.facility_list
    @service_providers = current_company.self_and_vendor_list
  end

  def bulk_add_invoice_values
    if params[:lr].present?
      if params[:lr][:manifest_number].present?
        @manifest = current_company.manifests.where(origin_facility_id: current_user.facility_ids, number: params[:lr][:manifest_number]).where(status: 'active').first
        @consignments = @manifest.lrs.select{ |l| l if l.invoice_number.blank? && (l.try(:transport_order_extension).blank? || !l.transport_order_extension.multi_invoice) } if @manifest.present?
        if @consignments.blank?
          flash[:notice] = "No consignments found for trip# #{params[:lr][:manifest_number]}"
          redirect_to bulk_add_invoice_criteria_consignments_path
        end
      elsif params[:lr][:service_provider_id].present? && params[:lr][:service_id].present? && params[:lr][:ready_for_pickup].present?
        @consignments = current_user.invoice_recordable_consignments(50, params[:lr][:service_provider_id], params[:lr][:pickup_branch_id], params[:lr][:service_id], params[:lr][:ready_for_pickup])
        if @consignments.blank?
          flash[:notice] = "No consignments found for the criteria."
          redirect_to bulk_add_invoice_criteria_consignments_path
        end
      else
        flash[:notice] = "Please enter Trip #"
        redirect_to bulk_add_invoice_criteria_consignments_path
      end
    else
      flash[:notice] = "Invalid entry"
      redirect_to dashboard_path
    end
  end

  def bulk_add_invoice
    count = 0
    unless params["consignments"].blank?
      params[:consignments].keys.each do |key|
        consignment = get_accessible_consignment(key).try(:master_lr)
        success = consignment.try(:update_invoice_number, params[:consignments][key])
        count += 1 if success
      end
      flash[:notice] = "Updated invoice number for #{count} consignment(s)."
      redirect_to bulk_add_invoice_criteria_consignments_path
    end
  end

  def bulk_record_delivery_criteria
    @facility_list = current_user.facility_list
    @service_providers = current_company.self_and_vendor_list_without_shipx_customer
  end

  def bulk_record_delivery_values
    unless params[:lr].blank?
      consignment_not_touched = false
      if params[:lr][:manifest_number].present?
        manifest = Manifest.where(service_provider_id: current_company_id).where(number: params[:lr][:manifest_number]).detect { |m| m.lane.is_delivery_lane? && m.dispatched? }
        if manifest.present?
          delivery_facilities = [params[:lr][:delivery_branch_id].to_i] if params[:lr][:delivery_branch_id].present?
          @consignments = manifest.lrs.select(&:dispatched?)
          @consignments = @consignments.select { |l| delivery_facilities.include?(l.serving_facility_at_destination_id) } if delivery_facilities.present?
          @consignments = @consignments.select(&:can_be_delivered?)
          params[:lr][:delivery_branch_id] = (delivery_facilities.present? && delivery_facilities.first) ||
                                               (manifest.lane.all_points.compact & current_user.facility_ids).last ||
                                               manifest.lane.all_points.compact.last ||
                                               current_user.facility_id
        end
      elsif params[:form_manifest] == nil && (params[:lr][:service_provider_id].blank? || params[:lr][:dispatch_date].blank?)
        flash[:error] = "Please enter values for Trip # or Service Provider and Dispatch Date"
        consignment_not_touched = true
        redirect_to bulk_record_delivery_criteria_consignments_path
      elsif (params[:form_manifest] == nil && params[:lr][:service_provider_id].present? && params[:lr][:dispatch_date].present?)
        curr_comp_id = current_company_id
        @consignments = []
        @consignments = current_user.deliverable_consignments(200, params[:lr][:dispatch_date], params[:lr][:delivery_branch_id], params[:lr][:service_provider_id] )
      end
      unless consignment_not_touched
        unless @consignments.blank?
          #Showing only first 200 consignments
          @consignments = @consignments[0..199]
        else
          flash[:notice] = "No deliverable consignments found for the criteria selected!"
          if params[:form_manifest] == nil
          redirect_to bulk_record_delivery_criteria_consignments_path
          else
          redirect_to manifest_url(params[:id])
          end
        end
      end
    else
      flash[:notice] = "Please enter the proper criteria"
      redirect_to dashboard_path
    end
  end

  def update_google_distance
    @facility_pair = @consignment.fetch_facility_pair
    if @facility_pair.present?
      origin_lat_long = @facility_pair.origin_coordinate.latlng
      desti_lat_long = @facility_pair.destination_coordinate.latlng
      if SidekiqWorker.is_worker_active?(UpdateGoogleDistanceWorker)
        Rails.logger.info("sidekiq ---UpdateGoogleDistanceWorker--- #{@facility_pair.id}")
        UpdateGoogleDistanceWorker.perform_async(current_company.id, origin_lat_long, desti_lat_long, @facility_pair.id)
      else
        Rails.logger.info("DJ ---UpdateGoogleDistanceWorker--- #{@facility_pair.id}")
        @facility_pair.send_later(:compute_and_save_google_distance, current_company, origin_lat_long, desti_lat_long)
      end
      flash[:notice] = "Check google distance after few mintues"
    else
      flash[:notice] = "Facility pair is not available"
    end

    redirect_to consignment_path(@consignment)
  end

  def bulk_record_delivery
    unless params[:consignments][:selected].blank?
      @total_selected = params[:consignments][:selected].to_h.count
      @success_recd_deli_count = 0
      @fail_recd_deli_count = 0
      error_value = []
      params[:consignments][:selected].each do |key, value|
        if value[:selected] == "1"
          @consignment = Lr.find(key)
          i = 0
          for lr_c in @consignment.lr_contents
            params["consignments"]["lr_content"] = {"#{i}" => {"units" => "#{lr_c.units}",
                                                    "units_delivered" => "#{lr_c.units}",
                                                    "units_damaged" => "#{lr_c.units_damaged}",
                                                    "id" => "#{lr_c.id}"}
                                                    }
            i += 1
          end
          params[:lr] = { "delivered_to_contact_name" => "#{value[:delivered_to]}",
                          "delivered_at" => "#{value[:delivery_date]} #{value[:delivery_time]}",
                          "delivered_at_location" => "#{@consignment.destination}",
                          "delivery_notes" => "",
                          "is_pod_copy_received" => "#{value[:pod_checked] == "1" ? "true" : "false"}",
                          "current_user_id" => "#{current_user.id}",
                          "pending_charge_updates"=>"false"
                        }
          params[:lr][:lr_contents_attributes] = params[:consignments][:lr_content]
          unless value[:reason_for_delay_code_id].blank?
            params[:lr][:reason_for_delay_code_id] = value[:reason_for_delay_code_id]
          end
          type = receipt_or_delivery(@consignment)
          if @consignment.record_pod_and_update_with_error_handling(params[:lr])
            @success_recd_deli_count += 1
          else
            Rails.logger.info("bulk delivery for #{@consignment.id} : #{@consignment.number} failed with #{@consignment.errors.full_messages.join(",")}")
            error_value += ["Lr#: #{@consignment.number} : #{@consignment.errors.full_messages.join(",")}"]
            @fail_recd_deli_count += 1
          end
        end
      end
      if @fail_recd_deli_count > 0
        flash[:notice] = "Recorded delivery for #{@success_recd_deli_count} consignments out of #{@total_selected} selected."
        flash[:error] = error_value.safe_join_for_html("<br/>")
        if params[:id] == nil
        redirect_to bulk_record_delivery_values_consignments_path(:lr => {:delivery_branch_id => params["params"]["lr"]["delivery_branch_id"], :manifest_number => params["params"]["lr"]["manifest_number"], :service_provider_id => params["params"]["lr"]["service_provider_id"], :dispatch_date => params["params"]["lr"]["dispatch_date"]})
        else
        redirect_to manifest_url(params[:id])
        end
      else
        flash[:notice] = "Recorded delivery for #{@success_recd_deli_count} consignments out of #{@total_selected} selected."
        if params[:id] == nil
        redirect_to bulk_record_delivery_criteria_consignments_path
        else
        redirect_to manifest_url(params[:id])
        end
      end
    end
  end

  def edit_delivered_consignment
    @consignment.delivered_at

    @consignment.vehicle_arrived_at_destination_at  if @consignment.is_full_load
    @barcoded_items = @consignment.barcoded_items.map { |item| item.received = true; item }
    @lr_contents = @consignment.display_lr_contents
    @consignment.temperature = @consignment.delivery_temperature
    render :action => "edit_delivered_consignment"
  end

  def update_edited_consignment
    type = receipt_or_delivery(@consignment)
    if @consignment.update_recorded_delivery_with_error_handling(params[:lr])
      flash[:notice] = "Successfully recorded #{type}."
      redirect_to consignment_path(@consignment)
    else
      @lr_contents = merge_lr_content_attrs(@consignment.display_lr_contents, params[:lr])
      render :action => "edit_delivered_consignment"
    end
  end

  def record_pod_event_by_scanning
    user_facility = current_user.try(:facility)
    @service_providers_list = current_company.self_and_vendor_list
    @event_types_for_pod_scan = EventMasterRecord.where("entity_type = 'Lr' and name in ('POD_COPY_RECEIVED', 'POD_COPY_RECEIVED_FOR_INVOICING', 'POD_DISPATCH_TO_COMMERCIAL', 'EPOD_COPY_VERIFIED')").select { |em| 
                                current_user.subscribed_creatable_event_types?(em.entity_type, em.name) }.compact.uniq.map { |em| [Event.humanized_for_drop_down(em.name), em.id] }
    if params[:lr].present?
      number = params[:lr][:lr_number]
      service_provider_id = params[:lr][:service_provider_id].try(:to_i)
      service_provider_id = nil unless @service_providers_list.map(&:last).include?(service_provider_id)
      service_provider = (service_provider_id == current_company.id) ? current_company : ServiceProvider.find_by_id(service_provider_id) if service_provider_id.present?
      consignment = service_provider.find_deliverable_consignment_by_number(number) if number.present? && service_provider.present?
      if consignment.present?
        consignment = consignment.outsourced_from_lr_id.present? ? consignment.outsourced_from_lr : consignment
      end
      if consignment.blank?
        flash[:notice] = "Enter valid Consignment/LR# Number"
        redirect_to record_pod_event_by_scanning_consignments_path
      elsif consignment.delivered_at.blank?
        flash[:notice] = "Enter Delivered Consignment/LR# Number"
        redirect_to record_pod_event_by_scanning_consignments_path
      elsif params[:lr][:event_master_record_id].blank?
        flash[:notice] = "Select Event Type"
        redirect_to record_pod_event_by_scanning_consignments_path
      elsif EventMasterRecord.find_by_id(params[:lr][:event_master_record_id]).try(:name) == Event::EPOD_COPY_VERIFIED && !consignment.epod_received?
        flash[:notice] = "EPOD not yet received"
        redirect_to record_pod_event_by_scanning_consignments_path
      else
      if consignment.validate_pod_status(params[:lr][:event_master_record_id].to_i)
        if consignment.can_record_pod? 
          if SidekiqWorker.is_worker_active?(UpdatePodRecordStatusWorker)
            Rails.logger.info("consignment---UpdatePodRecordStatusWorker---")
          
            UpdatePodRecordStatusWorker.perform_in(
              20.seconds,
              consignment&.class&.name,
              consignment&.id,
              current_user.try(:id),
              params[:lr][:event_master_record_id],
              params[:lr][:location_id],                    # optional location ID
              params[:lr][:event_occured_at_time]           # optional timestamp
            )
          
            Rails.logger.info("consignment---update_pod_record_status async---")
          else
            consignment.send_later(
              :update_pod_record_status,
              current_user.try(:id),
              params[:lr][:event_master_record_id],
              params[:lr][:location_id],
              params[:lr][:event_occured_at_time]
            )
          end
          
        end
        if consignment.events.create!(:creator_id => current_user.try(:id),
                                      :event_master_record_id => params[:lr][:event_master_record_id].to_i,
                                      :occurred_at => Time.current,
                                      :location_type => 'event_facility',
                                      :event_location_facility_id => user_facility.try(:id),
                                      :event_location => user_facility.try(:name),
                                      :description => 'Scanned POD')
          flash[:success] = "Successfully Recorded"
        else
          flash[:notice] = "Please enter the proper data"
          redirect_to dashboard_path
        end
      else
          flash[:error] = "Please enter valid Event type"
          redirect_to_referer_or_default record_pod_event_by_scanning_consignments_path
      end
      end
    end
  end

  def record_location
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def edit_products_in_confirm
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update_products_in_confirm
    @consignment.update_attributes(params[:lr])
    respond_to do |format|
      format.js
    end
  end

  def update_recorded_location
    unloaded_at_facility = Facility.find_by_id(params['lr']['unloaded_at_facility_id'])
    unload_time = Time.zone.parse(params['lr']['unload_date_and_time'])
    begin
      temperature = params[:lr][:temperature]
      split = @consignment.respond_to?(:parent_lr) && @consignment.parent_lr.present? && (@consignment.parent_lr.split? || @consignment.parent_lr.request_rto?)
      @consignment.record_location_for_lr(unloaded_at_facility, current_user, unload_time, temperature, split)
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      redirect_to record_location_consignment_path
    else
      redirect_to consignment_path(get_accessible_consignment(@consignment.id))
    end
  end

  def confirm_lr_form
    @service_providers = current_company.self_and_vendor_list_without_shipx_customer
  end

  def confirm_lr
    TransportOrder.transaction do
      begin
        @consignment.confirm_lr_transaction(params['lr'])
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @consignment.try(:reload).try(:number), consignment_path(@consignment))
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
      end
    end
    redirect_to consignments_path
  end

  def fetch_ba_list
    TransportOrder.transaction do
      @service_providers = []
      unless params['provided_service_option_id'].blank?
        provided_service = ProvidedServiceOption.find(params['provided_service_option_id']).try(:provided_service)
        @ftl = provided_service.try(:service).try(:is_full_load)
        if @ftl
          @truck_category_id = params['truck_category_id'].presence.try(:to_i) || @consignment.truck_category_id 
          if @truck_category_id.blank?
            truck_category = @consignment.shipper.try(:truck_categories).try(:first) || @consignment.service_provider.try(:truck_categories).try(:first)
            @truck_category_id = truck_category.try(:truck_category_id)
          end
        end
      end
      if provided_service.try(:outsourced?)
        @auto_gen_lr_number = @consignment.auto_generate_lr_number_for(Company.find_by_id(params['service_provider_id'])) if params['service_provider_id'].present?
        unless @ftl
          @consignment.update_attributes!(:provided_service_option_id => params['provided_service_option_id'].try(:to_i), :draft_lr => true)
        else
          @consignment.update_attributes!(:provided_service_option_id => params['provided_service_option_id'].try(:to_i), :truck_category_id => @truck_category_id, :draft_lr => true)
        end
        procurement_request = @consignment.get_or_build_procurement(current_user, create_responses=false)
        #@service_providers = procurement_request.responses.sort_by{|r| r.service_provider.rating.try(&:star).to_i}.reverse!.map { |response| [response.service_provider.name, response.service_provider.id, {"data-autogen-tracking-number" => response.auto_generate_lr_number?}] }
        @service_providers = current_company.valid_vendor_list_for(procurement_request).select{|sp| sp[1]}.presence || ["select", nil]
      end
      respond_to do |format|
        format.js
      end
    end
  end

  def confirm_lr_form_new
    @service_providers = []
  end

  def confirm_lr_new
    Rails.logger.info "[LR CONFIRMATION] Started confirm_lr_new for consignment_id: #{@consignment&.id}, params: #{params.to_unsafe_h}"

    if @consignment.outsourced? && params['secondary_service_provider_id'].blank?
      Rails.logger.warn "[LR CONFIRMATION] Missing secondary_service_provider_id for consignment_id: #{@consignment&.id}"
      flash[:error] = "Please select Service Provider"
      return redirect_back(fallback_location: consignments_path)
    end
    if params['lr']['should_generate_lr_number'].to_s != 'true' && params['lr']['number'].blank?
      Rails.logger.warn "[LR CONFIRMATION] Missing LR number for consignment_id: #{@consignment&.id}"
      flash[:error] = "Please provide Lr number"
      return redirect_back(fallback_location: consignments_path)
    end

    if params['lr']['loading_finished_at'].present? && Time.zone.parse(params['lr']['loading_finished_at']) > Time.current
      Rails.logger.warn "[LR CONFIRMATION] Pickup At is in the future for consignment_id: #{@consignment&.id}"
      flash[:error] = "Pickup At cannot be in future"
      return redirect_back(fallback_location: consignments_path)
    end

    Rails.logger.info "[LR CONFIRMATION] Enqueuing async_confirm_lr_new for consignment_id: #{@consignment&.id}, user_id: #{current_user.id}"
    if SidekiqWorker.is_worker_active?(SendAsyncJobWorker)
      Rails.logger.info("consignments-controller---confirm_lr_new---SendAsyncJobWorker---")
      SendAsyncJobWorker.set(queue: 'default').perform_in(20.seconds, @consignment.class.name, @consignment.id, params.to_unsafe_h, current_user.id)
    else
      Rails.logger.info("consignments-controller---confirm_lr_new---DelayedJob---")
      @consignment.send_later(:async_confirm_lr_new, params.to_unsafe_h, current_user.id)
    end

    Rails.logger.info "[LR CONFIRMATION] Enqueued async job successfully for consignment_id: #{@consignment&.id}"
    flash[:notice] = "LR confirmation is in process. Please refresh after some time."
    redirect_to consignments_path
  end

  def confirm_lr_new_old
    TransportOrder.transaction do
      begin
        raise "Please provide Lr number" if params['lr']['should_generate_lr_number'].to_s != 'true' && params['lr']['number'].blank?
        raise "Pickup At cannot be in future" if params['lr']['loading_finished_at'].present? && Time.zone.parse(params['lr']['loading_finished_at']) > Time.current
        @consignment.confirm_lr_new_transaction(params['lr'])
        check_box_based_lr_unload
        date, slot = params[:delivery_appointment].present? && params[:delivery_appointment][:slot].split(',')
        @consignment.try(:reload).update_delivery_slot!({appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i}) if date.present? && slot.present?
        @consignment.create_or_update_transport_order_extension!(params["toe"]) if params["toe"].present?
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @consignment.try(:reload).try(:number), consignment_path(@consignment))
        active_manifest = @pickup_manifest.present? ? @pickup_manifest : @consignment.active_delivery_manifest
        redirect_to active_manifest.present? ? manifest_path(active_manifest) : consignments_path
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        @consignment.procurement_request.try(:destroy)
        @consignment_number = params.try(:[], :lr).try(:[], :number).presence
        @service_providers = @consignment.outsourced? ? current_company.valid_vendor_list_for(@consignment.get_or_build_procurement(current_user, create_responses=false)) : []
        render :action => 'confirm_lr_form_new'
      end
    end
  end

  def fetch_ba_list_new
    TransportOrder.transaction do
      @service_providers, attrs, @provided_service = [], {:draft_lr => true}, ProvidedServiceOption.find_by_id(params['provided_service_option_id']).try(:provided_service)
      if @provided_service.present?
        @ftl = @provided_service.try(:service).try(:is_full_load)
        attrs[:provided_service_option_id] = params['provided_service_option_id'].try(:to_i)
        attrs[:truck_category_id] = params['truck_category_id'].presence.try(:to_i) || @consignment.truck_category_id || current_company.serviced_truck_categories.try(:first).try(:truck_category_id) if @ftl
        @provided_service.try(:outsourced?) ? @consignment.update_attributes(attrs) : @consignment.assign_attributes(attrs)
        @service_providers = current_company.valid_vendor_list_for(@consignment.get_or_build_procurement(current_user, create_responses=false)).select{|sp| sp[1]}.presence || ["select", nil] if @provided_service.try(:outsourced?)
      end
      respond_to do |format|
        format.js
      end
    end
  end

  def new_additional_lr
    @manifest = current_company.manifests.find(params[:manifest_id])
    @lr, @service_providers = @consignment.dup, []
    build_lr_contents_to_lr(@lr, @consignment)
  end

  def create_additional_lr
    @manifest = current_company.manifests.find(params[:manifest_id])
    @lr = Lr.new(@consignment.attributes.with_indifferent_access.except(:is_closed, :state, :outsourced_from_lr_id, :invoice_id, :contract_id, :total_charge, :rating_rule_id, :current_location_facility_id))
    begin
      TransportOrder.transaction do
        inv_numbers = params[:lr][:consignment_invoice_attributes].map{|k,v| v["invoice_number"]}
        repeated_invoice_number = inv_numbers.count_by{ |e| e }.select { |k, v| v > 1 }.keys
        raise "Duplicate Invoice Number entered - #{repeated_invoice_number}" if repeated_invoice_number.present?
        @lr.confirm_lr_new_transaction(params['lr'])
        if params[:lr].try(:[], :loading_finished_at).present?
          pickup = params[:lr][:loading_finished_at].presence && Time.zone.parse(params[:lr][:loading_finished_at])
          @lr.record_pickup_and_save(current_user, {loading_finished_at: pickup})
        end
        pickup_manifest = @lr.confirmed? ? @consignment.active_pickup_manifest : nil
        if pickup_manifest.present?
          pickup_manifest.add_lrs([@lr.id], pickup_manifest.origin_facility)
          pickup_manifest.unload_lrs([@lr], pickup_manifest.final_destination_facility, current_user) if params[:can_unload] == "true"
        end
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @lr.try(:reload).try(:number), consignment_path(@lr))
        redirect_to pickup_manifest.present? ? manifest_path(pickup_manifest) : consignments_path
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      @service_providers = @lr.outsourced? ? current_company.valid_vendor_list_for(@lr.get_or_build_procurement(current_user, create_responses=false)) : []
      @lr.lr_contents.delete_all
      @lr = current_company.lrs.build(params[:lr])
      build_lr_contents_to_lr(@lr, @consignment)
      render :action => 'new_additional_lr'
    end
  end

  def build_lr_contents_to_lr(lr, consignment)
    consignment.display_lr_contents.map{|p| lr.lr_contents.new({product_id: p.product_id, product_name: p.product_name, unit_type: p.unit_type, length: p.length, width: p.width, height: p.height, weight_input: p.weight_input, weight_measure: p.weight_measure, uom: p.uom})}
  end

  def last_five_events
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def draft_lr_details

  end

  def remove_dos

  end

  def confirm_remove_dos
    begin
      Lr.transaction do
        params['delivery_order']=params['delivery_order'].map{|l| l.split('|')}.flatten.compact
        if (@consignment.lr_contents.count == params['delivery_order'].count)
          flash[:error] = "All delivery orders selected"
          redirect_to remove_dos_consignment_path(@consignment)
        elsif params['delivery_order'].present? && @consignment.confirmed?
            if @consignment.consolidatable?
              new_lr = @consignment.find_consolidatable_consignment
              if new_lr.present?
                @consignment.move_lr_contents(new_lr, params['delivery_order'])
              end
              if new_lr.blank?
                new_lr = @consignment.draft_split_lr_creation(params['delivery_order'], true)
              end
                redirect_to consignment_path(new_lr)
            else
              new_draft_lr = @consignment.draft_split_lr_creation(params['delivery_order'])
              redirect_to consignment_path(new_draft_lr) if new_draft_lr.present?
            end
        else
          flash[:notice] = "Delivery order not selected."
          redirect_to consignments_path
        end
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      redirect_to consignments_path
    end
  end

  def split_lrs

  end

  def confirm_split_lr
    begin
      Lr.transaction do
        if (@consignment.lr_contents.count == params['delivery_order'].count)
          flash[:error] = "All delivery orders selected"
          redirect_to split_lrs_consignment_path(@consignment)
        elsif params['delivery_order'].present?
          new_draft_lr = @consignment.draft_split_lr_creation(params['delivery_order'])
          redirect_to consignment_path(new_draft_lr) if new_draft_lr.present?
        else
          flash[:notice] = "Delivery order not selected to split."
          redirect_to consignments_path
        end
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      redirect_to consignments_path
    end
  end

  def move_delivery_orders
    begin
      Lr.transaction do
        params['delivery_order']=params['delivery_order'].map{|l| l.split('|')}.flatten.compact
        if (@consignment.lr_contents.count == params['delivery_order'].count)
          redirect_to confirm_lr_form_consignment_path(@consignment)
        elsif params['delivery_order'].present?
          new_draft_lr = @consignment.draft_split_lr_creation(params['delivery_order'],@consignment.try(:transport_order_extension).try(:consolidate) )
          redirect_to confirm_lr_form_consignment_path(new_draft_lr) if new_draft_lr.present?
        else
          flash[:notice] = "Delivery order not selected to split."
          redirect_to consignments_path
        end
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      redirect_to consignments_path
    end
  end

  def fetch_special_services
    get_consignment if params[:id].present?
    lr = @consignment.presence || Lr.new
    ss_list = SpecialService.list_by_pso(params[:provided_service_option_id])
    @special_service_lines = ss_list.map{ |ss|
      lr.display_special_service_lines.select { |ssl| ssl.special_service_id == ss.last }.presence ||
      lr.try(:master_lr).special_service_lines.build(special_service_id: ss.last)
    }.flatten.compact
    respond_to do |format|
      format.js
    end
  end

  def edit_delivery_appointment
    render_facebox_block
  end

  def update_delivery_appointment
    e_attrs = {:notes => params[:delivery_appointment].present? &&  params[:delivery_appointment][:notes].present? ? params[:delivery_appointment][:notes] : nil}
    date, slot = params[:delivery_appointment].present? && params[:delivery_appointment][:slot].split(',')
    respond_to do |format|
      if date.present? && slot.present? && @consignment.update_delivery_slot!({appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i},e_attrs)
        flash[:notice] = "Successfully Delivery Appointment updated "
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      elsif date.blank? && slot.blank? && @consignment.update_delivery_slot!({appointment_slot_date: nil, appointment_slot_id: nil},e_attrs, true)
        flash[:notice] = "Successfully Delivery Appointment updated "
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      else
        flash[:error] = "Failed to update Delivery Appointment."
        format.html {render :action => :edit_delivery_appointment}
      end
    end
  end

  def map
  end

  def edit_lr_number
    render_facebox_block
  end

  def edit_notes
    render_facebox_block
  end

  def update_notes
      if @consignment.update_attributes(params[:lr])
        flash[:notice] = "Successfully updated Notes."
      else
        flash[:error] = "Failed to update Notes."
      end
    redirect_to(consignment_path(@consignment))
  end

  def edit_tracking_mobile_number
    render_facebox_block
  end

  def update_tracking_mobile_number
    begin
      parent_transport_order_extension = @consignment.requestable.try(:transport_order_extension)
      driver_mobile_number = TranstechHelper.normalize_phone(params[:lr][:tracking_mobile_number], false, params[:lr][:country_code]).presence || params[:lr][:tracking_mobile_number].presence
      if parent_transport_order_extension.update_attributes(driver_mobile_number: driver_mobile_number, updater_id: current_user.try(:id))
        flash[:notice] = "Successfully updated Driver Mobile Number."
      else
        message = parent_transport_order_extension.errors.full_messages.join(', ')
        flash[:error] = message.presence || "Failed to update Driver Mobile Number."
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
    end

    redirect_to(request.referer || consignment_path(@consignment))
  end

  def update_lr_number
    begin
      if @consignment.change_lr_number(params[:lr][:number])
        flash[:notice] = "Successfully updated LR Number"
      else
        flash[:error] = "Failed to update LR Number"
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
    end

    redirect_to(consignment_path(@consignment))
  end

  def master_to_pay_info
    @consignment = @consignment.primary_lr_value_of(:itself)
    @payable = @consignment.to_pay_payable
    render_facebox_block
  end

  def cod_payment_form
    @consignment = Lr.find_by_id(params[:id])
    @consignment.build_cod_payment if @consignment.try(:cod_payment).blank?
    @payment_modes   = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Receipt", nil, true)
    render_facebox_block
  end

  def cod_payment
    @consignment = Lr.find_by_id(params[:id])
    if @consignment.update_attributes(params[:lr])
      flash[:notice] = "Successfully recorded COD Amount."
      redirect_to params[:return_url].present? ? params[:return_url] : consignment_path(@consignment)
    else
      @payment_modes = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Receipt", nil, true)
      flash[:error] = @consignment.errors.full_messages.safe_join_for_html('<br/>')
      render :action => 'cod_payment_form'
    end
  end

  def fetch_appointment_slots
    shipper = Company.find(params[:shipper_id])
    consignee = Company.find(params[:consignee_id])
    service_provider = Company.find(params[:service_provider_id])
    provided_service_option = ProvidedServiceOption.find(params[:service_option_id])
    
    company_ids = [consignee, shipper, service_provider]
    slots = AppointmentSlot.get_appointment_slots_for(company_ids, provided_service_option)
    slots.flatten
    
    slots.present? ? (render json: slots) : (head :ok)
  end

  def get_consumer_address_type
    facility = Facility.find_by_id(params[:facility_id]) if params[:facility_id].present?
    shipper = Company.find_by_id(facility.present? ? facility.try(:company_id) : params[:shipper_id])
    render json: {consignor_address_type: shipper.try(:consignor_address_type), consignee_address_type: shipper.try(:consignee_address_type)}
  end

  def get_internal_consignment_pods
    @pods = @consignment.try(:internal_consignment_pods).includes(:pod, :lr).map(&:pod).compact
  end

  def add_pods
    # @pods = Pod.joins(:internal_consignment_pod).where("internal_consignment_pods.lr_id = ?", @consignment)
    @pods = @consignment.try(:internal_consignment_pods).includes(:pod, :lr).map(&:pod).compact
  end

  def trigger_eway_bill_validation
    @consignment.trigger_eway_bill_validation
    flash[:notice] = "Triggered Eway Bill validations"
    redirect_to consignment_path(@consignment)
  end

  def trigger_eway_bill_for_single_ci
    ci = @consignment.consignment_invoice.where(id: params[:ci]).last

    ci.update_attributes!(force_validate: true)
    ci.verify_eway_eligibility_and_trigger

    flash[:notice] = "Triggered Eway Bill for invoice ##{ci.invoice_number}"
    redirect_to consignment_path(@consignment)
  end 

  def eway_bill_required_on_lr_creation
    _required = params[:shipper_id].present?
    _shipper = Company.find_by_id(params[:shipper_id])
    _required =  _required && _shipper.present? && _shipper.eway_process_required?

    render json:  { is_eway_req: _required }
  end

  def exempt_eway_bill_process
    render_facebox_block
  end

  def submit_exemption
    if @consignment.exempt_eway_bill_process(params)
      flash[:notice] = "Eway bill process exempted successfully"
    else
      flash[:error] = "Update Failed - Please retry"
    end
    redirect_to consignment_path(@consignment)
  end

  def consignment_invoice_exempt_eway_bill
    @consignment_invoice = @consignment.consignment_invoice.where(id: params[:ci]).last
    render_facebox_block
  end

  def consignment_invoice_undo_exempt_eway_bill
    @consignment_invoice = @consignment.consignment_invoice.where(id: params[:ci]).last
    render_facebox_block
  end

  def update_exemption_for_eway_bill
    ci = @consignment.consignment_invoice.where(id: params[:ci]).last
    
    if ci.exempt_eway_bill(params)
     flash[:notice] = "Eway bill exempted successfully for invoice ##{ci.invoice_number}"
    else
     flash[:error] = "Update Failed - Please retry"
    end

    redirect_to consignment_path(@consignment)
  end 

  def undo_exempt_eway_bill
    ci = @consignment.consignment_invoice.where(id: params[:ci]).last
    
    if ci.undo_exempt_eway_bill(params)
     flash[:notice] = "Eway bill exemption removed successfully for invoice ##{ci.invoice_number}"
    else
     flash[:error] = "Update Failed - Please retry"
    end
    redirect_to consignment_path(@consignment)
  end 

  def deps_incident_form
  end

  def deps_incident
    if params[:by_units] == "on"
      params[:package_labels] = []
    elsif params[:by_package] == "on"
      params[:units] = nil
    end
    package_labels = params[:package_labels].reject { |c| c.blank? }
    if params[:by_package] == "on" && package_labels.count == 0
      flash[:error] = "Package labels required to record DEPS"
      redirect_to deps_incident_form_consignment_path(@consignment)
    elsif @consignment.build_deps_incident(params[:consignment][:deps_incidents], package_labels, current_user, params[:units], params[:images])
      flash[:notice] = "DEPS Incident created."
      redirect_to consignment_path(@consignment)
    else
      flash[:error] = @consignment.errors.present? ? @consignment.errors.full_messages.join(",") : "Failed to create DEPS Incident."
      redirect_to consignment_path(@consignment)
    end
    
  end 

  def get_deps_incidents
   @deps =@consignment.child_lrs.present? ? (@consignment.child_lrs.map(&:deps_incidents).flatten.compact + @consignment.try(:deps_incidents).compact) : @consignment.try(:deps_incidents).compact
  end

  def edit_branch_form
    render_facebox_block
  end

  def update_branch
      respond_to do |format|
      if params[:lr].present? && @consignment.can_edit_pickup_or_delivery_branch?(current_user) && @consignment.update_attributes!(params[:lr].merge("serving_facility_changed_manually"=> "true"))
        flash[:notice] = "Successfully updated Pickup/Delivery branch."
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      else
        flash[:error] = "Failed to update the branch."
        format.html {render :action => :edit_branch_form}
      end
    end
  end

  def refresh_ewb_ownership
    @consignment.refresh_ewb_ownership_if_required
    flash[:notice] = "Refresh Owner details - Triggered. Please check after few minutes"
    redirect_to consignment_path(@consignment)
  end

  def rate_inquiry_form
    @consignment = Lr.new
    @consignment.lr_contents.build
  end

  def rate_inquiry
   begin
      Lr.transaction do
      params[:lr].delete(:shipper_name) if params[:lr].try(:[], :shipper_name).present?
      @date = params[:lr].delete(:inquiry_date) if params[:lr].try(:[], :inquiry_date).present?
      params["lr"]["weight"] = 1 if params[:lr].try(:[], :weight).blank?
      _lr_contents = params[:lr].try(:[], :lr_contents_attributes)
      params["lr"]["volume"] = 1 if params[:lr].try(:[], :volume).blank? && _lr_contents["0"]["product_name"].blank?
      @unit_type = _lr_contents["0"]["unit_type"]
      @consignment   = current_company.lrs.build(params[:lr])

      @consignment.try(:set_volume_if_empty)
      @consignment.try(:set_serving_facilities_if_empty)
      @charge_line_items = @consignment.compute_rate_for_inquiry
      @consignment.try(:set_is_full_load_flag_and_service_name)
      @gst = Gst.is_cgst_applicable?(@consignment&.contract, @consignment&.tax_service) ? @consignment&.service&.cgst_rate2 + @consignment&.service&.sgst_rate2 : @consignment&.service&.igst_rate2
      @charge_line_items = [] if @consignment.total_charge.to_f == 0.0
      @charge_line_items = @charge_line_items.select { |cl| cl&.description == "freight_charge" || cl.total_charge.to_f > 0.0}
      @charge_line_items
      raise Exception
     end
   rescue Exception => e
   end
  end

  def buy_side_rate_inquiry_form
    @document = Challan.new
  end

  def buy_side_rate_inquiry
   params[:challan].delete(:service_provider_name) if params[:challan].try(:[], :service_provider_name).present?
   @date = params[:challan].delete(:inquiry_date) if params[:challan].try(:[], :inquiry_date).present?
   params[:challan][:weight] = 1 if params[:challan].try(:[], :weight).blank?
   params[:challan][:volume] = 1 if params[:challan].try(:[], :volume).blank?
   pso = ProvidedServiceOption.where(id: params[:challan][:provided_service_option_id]).last
   @document = pso.is_full_load_service? ? current_company.challans.new(params[:challan]) : current_company.outgoing_lrs.new(params[:challan])
   @document.provided_service_option_id = @document.service_provider.default_provided_service_option_for(pso&.provided_service&.service, pso.service_option).try(:id) if pso.present?
   @document.try(:set_serving_facilities_if_empty) if @document.is_a?(Lr)
   @charge_line_items = @document.compute_rate_for_inquiry

   @document.service_id = @document.provided_service_option&.service_id
   @gst = Gst.is_cgst_applicable?(@document&.contract, @document&.tax_service) ? @document&.service&.cgst_rate2 + @document&.service&.sgst_rate2 : @document&.service&.igst_rate2
   @charge_line_items = [] if @document.total_charge.to_f == 0.0
   @charge_line_items = @charge_line_items.select { |cl| cl&.description == "freight_charge" || cl.total_charge.to_f > 0.0}
   @charge_line_items
  end

  def fetch_transit_time_of_service_form
  end

  def transit_time_of_service
    params[:lr].delete(:shipper_name)
    @consignment   = current_company.lrs.build(params[:lr])
    @consignment.try(:set_serving_facilities_if_empty)
    @service_lanes  = @consignment.get_service_lane
    @service_lane   = @service_lanes.first
    @middle_mile_transit_tm, @pickup_transit_tm, @delivery_transit_tm = @consignment.get_transit_time_for_inquiry(@service_lanes)
    @total_days     = [@middle_mile_transit_tm&.first.to_i, @pickup_transit_tm&.first.to_i, @delivery_transit_tm&.first.to_i].sum
    @total_hours    = [@middle_mile_transit_tm&.last.to_i, @pickup_transit_tm&.last.to_i, @delivery_transit_tm&.last.to_i].sum
    render_facebox_block
  end

  def validate_customer
    customer_id = params["customer_id"]
    customer = current_company.customers.where(id: customer_id).last if customer_id.present?
    is_valid_customer = customer.present?

    is_valid_origin_pin = params["consignor_pin"].present? ? TranstechHelper.valid_pin?(params["consignor_pin"], params["consignor_state"]) : true
    is_valid_destination_pin = params["consignee_pin"].present? ? TranstechHelper.valid_pin?(params["consignee_pin"], params["consignee_state"]) : true
    render :json=> {valid_customer: is_valid_customer, valid_consignor_pin: is_valid_origin_pin, valid_consignee_pin: is_valid_destination_pin }
  end

  def validate_vendor
    vendor_id = params["vendor_id"]
    vendor    = current_company.vendors.where(id: vendor_id).last if vendor_id.present?
    is_valid_vendor = vendor.present?

    is_valid_origin_pin = params["consignor_pin"].present? ? TranstechHelper.valid_pin?(params["consignor_pin"], params["consignor_state"]) : true
    is_valid_destination_pin = params["consignee_pin"].present? ? TranstechHelper.valid_pin?(params["consignee_pin"], params["consignee_state"]) : true
    render :json=> {valid_vendor: is_valid_vendor, valid_consignor_pin: is_valid_origin_pin, valid_consignee_pin: is_valid_destination_pin }
  end

  def get_reason_codes
    respond_to do |format|
      format.js
    end
  end

 protected

  def get_event_attrs(attrs)
    e_attrs = attrs[:event]
    event_description = "#{e_attrs[:description]} "
    if attrs[:delivery_ref1_type].present? && attrs[:delivery_ref1].present? || attrs[:delivery_ref2_type].present? && attrs[:delivery_ref2].present?
      event_description += "Ref1 type (#{@consignment.delivery_ref1_type} => #{attrs[:delivery_ref1_type]}) " if @consignment.delivery_ref1_type.to_s != attrs[:delivery_ref1_type]
      event_description += "Ref1 (#{@consignment.delivery_ref1} => #{attrs[:delivery_ref1]}) " if @consignment.delivery_ref1.to_s != attrs[:delivery_ref1]
      event_description += "Ref2 type (#{@consignment.delivery_ref2_type} => #{attrs[:delivery_ref2_type]}) " if @consignment.delivery_ref2_type != attrs[:delivery_ref2_type]
      event_description += "Ref2 (#{@consignment.delivery_ref2} => #{attrs[:delivery_ref2]}) " if @consignment.delivery_ref2 != attrs[:delivery_ref2]
    end
    e_attrs[:description] = event_description
    return e_attrs
  end

  def update_eventable_params(attrs, event=nil)
    return true unless event.try(:event_type) == Event::RECEIVED_BY_CONSIGNEE
    return false if (attrs[:delivery_ref1].blank? && attrs[:delivery_ref1_type].present?) ||
                      (attrs[:delivery_ref2].blank? && attrs[:delivery_ref2_type].present?)
    @consignment.create_or_update_transport_order_extension!(delivery_ref1: attrs[:delivery_ref1], 
                                                             delivery_ref2: attrs[:delivery_ref2],
                                                             delivery_ref1_type: attrs[:delivery_ref1_type],
                                                             delivery_ref2_type: attrs[:delivery_ref2_type])
  end

  def split_city_state(city_and_state)
    return unless city_and_state.present?
    split = city_and_state.split(",")
    [split.shift.try(:strip), split.pop.try(:strip)]
  end

  def set_menu
    if request.referer.present? && request.referer.split('/').last == "deliveries"
      set_menu_to_deliveries
    else
      set_menu_to_bookings
    end
  end

  def set_menu_on_company_type
    if shipper?
      set_menu_to_quotes
    else
      set_menu_to_bookings
    end
  end

  def get_vehicle_orders
    VehicleOrder.find_by_id(params[:id])
  end

  def set_oc
    cc = CategoryCode.code_objects_for_name(params[:consignment_type], "ConsignmentType", current_company.id).first if params[:consignment_type].present?
    params[:oc] = (cc.reference_1 != "INBOUND").to_s if cc.present?
    params[:system_consignment_type] = cc&.reference_1
  end

  def get_consignment
    if params[:type] == "VehicleOrder"
      @consignment = get_vehicle_orders # pass vehicle order as consignment for dispatch
      return @consignment
    end

    if service_provider?
      @consignment = current_user.find_service_provider_consignment(params[:id])
    elsif shipper?
      @consignment = current_user.find_shipper_consignment(params[:id])
    end
    unless @consignment
      flash[:notice] = "Sorry, no such consignment found"
      redirect_to_referer_or_default consignments_path
    end
  end

  def get_master_consignment
    @consignment = get_accessible_consignment(params[:id]).try(:master_lr)
    unless @consignment
      flash[:notice] = "Sorry, no such consignment found"
      redirect_to_referer_or_default consignments_path
    end
  end

  def get_accessible_consignment(id)
    temp = nil
    if service_provider?
      temp = current_user.find_service_provider_consignment(id) || current_user.find_outsourced_from_consignment(id)
    elsif shipper?
      temp = current_user.find_shipper_consignment(id)
    end
    temp
  end

  def set_menu_to_deliveries_or_bookings
    @from == DELIVERIES ? set_menu_to_deliveries : set_menu_to_bookings
  end

  def filter_consignments(consignments)
    current_company_id = current_company.id
    consignments.select { |c| c && (c.shipper_id == current_company_id || c.consignor_company_id == current_company_id ||
                              c.consignee_company_id == current_company_id )}
  end

  def get_barcoded_items
    @new_barcode_item = @consignment.barcoded_items.build
    @existing_barcoded_items = @consignment.barcoded_items - [@new_barcode_item]
  end

  def get_eta_modified_event
    eta_modified_event_master_record_id = Lr.eta_modified_event_master_record_id
    event = @consignment.events.detect { |e| e.event_master_record_id == eta_modified_event_master_record_id && e.new_record? }
    if event.present?
      @eta_modified_event = event
    else
      @eta_modified_event = build_new_event(@consignment, {:event_master_record_id => eta_modified_event_master_record_id,
                                                           :location_type => 'city'})
    end
  end

  def tracking_url
    @consignment.service_provider.get_tracking_url(@consignment.number)
  end

  def set_from
    if params[:tab]
      @from = params[:tab]
    elsif params[:referer]
      @from = params[:referer].split('#').try(:last)
    else
      @from = params[:action]
    end
    @from = 'index' unless [DELIVERIES, 'challans', 'index'].include?(@from)
  end

  def receipt_or_delivery(consignment)
    consignment.receipt?(current_user) ? 'receipt' : 'delivery'
  end

  def booking_and_form_type_hash(is_booking, printable_consignment_id=nil, oc=nil)
    Hash.new.tap do |h|
      h[:type] = :booking if is_booking
      h[:form_type] = params[:form_type] if params[:form_type].present?
      h[:print_consignment] = printable_consignment_id if params[:form_type].presence.eql?("turbo") && printable_consignment_id.present?
      h[:oc] = oc if oc.present?
    end
  end

  def get_new_template(form_type, outbound=nil)
   form_type.present? && ["turbo", "record_turbo", "record_internal", "turbo_outsourced", "turbo_outsourced_manual"].include?(form_type) ? "turbo_new" : "new"
  end

  def merge_lr_content_attrs(lr_contents, attrs)
    return [] unless lr_contents.present?
    return lr_contents unless attrs.present? && attrs[:lr_content_attributes].present?
    attrs[:lr_content_attributes].values.each do |hash|
      lr_content = lr_contents.detect { |c| hash[:id] == c.id }
      if lr_content.present?
        lr_content.units_delivered = attrs[:units_delivered]
        lr_content.units_damaged = attrs[:units_damaged]
      end
    end
    lr_contents
  end

  def check_box_based_lr_unload
    @pickup_manifest = @consignment.confirmed? ? @consignment.active_pickup_manifest : nil
    if @pickup_manifest.present?
      @pickup_manifest.unload_lrs([@consignment], @pickup_manifest.final_destination_facility, current_user) if params[:can_unload] == "true"
      if @pickup_manifest.is_out_for_pickup? && params[:can_unload] == "true" || params[:lr].try(:[], :loading_finished_at).present?
        pickup_time = params[:lr][:loading_finished_at].presence && Time.zone.parse(params[:lr][:loading_finished_at]) || (Time.current - 1.minute)
        @consignment.record_pickup_and_save(current_user, {loading_finished_at: pickup_time})
      end
    end
  end

  def modify_description(description, reason_code, event_type)
    _desc =  [reason_code.try(:name), description].reject(&:blank?).join(" - ").presence
    _desc = "Delivery Attempt Failed" if _desc.blank? && event_type == Event::DELIVERY_ATTEMPT_FAILED
    _desc
  end

  def process_pod_updates(consignment, event_params)
    return unless consignment.can_record_pod?
    if SidekiqWorker.is_worker_active?(UpdatePodRecordStatusWorker)
      Rails.logger.info("consignment---UpdatePodRecordStatusWorker---")
    
      UpdatePodRecordStatusWorker.perform_in(
        20.seconds,
        consignment&.class&.name,
        consignment&.id,
        current_user.id,
        event_params[:event_master_record_id],
        event_params[:event_location_facility_id],
        event_params[:occurred_at]
      )
    
      Rails.logger.info("consignment---update_pod_record_status async---")
    else
      consignment.send_later(
        :update_pod_record_status,
        current_user.id,
        event_params[:event_master_record_id],
        event_params[:event_location_facility_id],
        event_params[:occurred_at]
      )
    end
    
  end

  def update_manifest_lr(consignment, event, reason_code)
    return if event.blank? || event.event_type != Event::DELIVERY_ATTEMPT_FAILED
    manifest_lr = consignment.manifest_lrs.find_by_manifest_id(consignment.manifests.select(&:delivery?).last)
    if manifest_lr.present?
      manifest_lr.update_attributes!(delivery_attempted: true, delivery_attempt_reason_code_id: reason_code.try(:id))
      manifest_lr.unloaded? ? manifest_lr.update_attributes!(status: ManifestLr::STATUS_UNLOADED_DELIVERY_ATTEMPTED )
                            : nil
    end
  end


end
