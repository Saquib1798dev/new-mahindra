class OldConsignmentsController < DesktopController
  before_action :login_required, :except => [:track_shipment]
  before_action :service_provider_login_required,     :except => [:index, :show, :record_event, :event_update, :attach_doc, :search,
                                                                  :record_delivery, :delivery_update, :doc_update, :print, :print_picklist, :print_labels,
                                                                  :edit_invoice, :invoice_update, :invoice_update_in_ci,
                                                                  :edit_barcoded_items, :update_barcoded_items, :delete_barcoded_item,
                                                                  :cancel_secondary_form, :cancel_secondary,:split_lrs,:remove_dos,:confirm_remove_dos,
                                                                  :cancel, :cancel_form, :track_shipment, :record_pick_details, :pick_details_update, :unpick, :bulk_add_invoice,
                                                                  :edit_delivered_consignment, :update_edited_consignment, :confirm_lr_form, :confirm_lr, :confirm_lr_form_new, :confirm_lr_new, :draft_lr_details, :new_additional_lr, :create_additional_lr,
                                                                  :close_form, :close, :record_return, :return_update, :split_form, :split, :request_rto_form, :request_rto]
  before_action :only => [:edit_hold_status, :update_hold_status] {|c| c.authorize_filter(:add_consignment_hold) }
  before_action :only => [:new_from_manifest, :create_from_manifest] {|c| c.authorize_filter(:can_create_consignments_on_manifest) }
  before_action :only => [:edit_service, :service_update] {|c| c.authorize_filter(:can_edit_service_on_consignments) }
  before_action :only => [:cancel, :cancel_form] {|c| c.authorize_filter(:cancel_consignment) }
  before_action :only => [:close, :close_form] {|c| c.authorize_filter(:close_consignment) }
  before_action :only => [:new, :create] {|c| c.authorize_filter([:book_turbo_consignment, :record_turbo_consignment,  :book_turbo_outsourced_consignment, :book_turbo_outsourced_manual_consignment]) }
  before_action :only => [:email, :email_form] {|c| c.authorize_filter(:email_lr) }
  before_action :only => [:print] {|c| c.authorize_filter(:generate_lr_print) }
  before_action :only => [:search] {|c| c.authorize_filter(:search_consignments) }
  before_action :only => [:split, :split_form] {|c| c.authorize_filter(:split_consignment) }
  before_action :only => [:show, :index] {|c| c.authorize_filter(:view_consignments) }
  before_action :only => [:record_event] {|c| c.authorize_filter(:record_events) }
 
  before_action :set_from
  before_action :set_menu_to_bookings,                :except => [:deliveries, :show, :record_event, :event_update, :search, :index,
                                                                  :edit_hold_status, :edit_secondary_service_provider]
  before_action :set_menu_to_deliveries,              :only   => [:deliveries]
  before_action :set_menu_to_deliveries_or_bookings,  :only   => [:search, :show]
  before_action :set_menu,                            :only   => [:record_event, :event_update,
                                                                  :edit_hold_status, :edit_secondary_service_provider]
  before_action :set_menu_on_company_type,            :only   => [:index]
  before_action :get_consignment,                     :only   => [:show, :edit, :update, :print, :email, :email_form, :print_picklist, :print_labels, :record_event, :event_update,
                                                                  :attach_doc, :doc_update, :record_pickup, :pickup_update, :pickup_attempt,
                                                                  :record_delivery, :delivery_update, :new_facility_pair, 
                                                                  :create_facility_pair,:update_products_in_confirm,:edit_products_in_confirm, :cancel, :cancel_form, :edit_service,
                                                                  :cancel_secondary_form, :cancel_secondary,:split_lrs,:confirm_split_lr,
                                                                  :delete_content, :edit_eta, :update_eta,:remove_dos,:confirm_remove_dos,
                                                                  :edit_barcoded_items, :update_barcoded_items, :delete_barcoded_item,
                                                                  :record_pick_details, :pick_details_update, :unpick,
                                                                  :service_update, :edit_pickup, :update_pickup,:get_all_events,
                                                                  :edit_secondary_service_provider, :update_secondary_service_provider, :update_service_lane, :dispatch_form,
                                                                  :edit_delivered_consignment, :update_edited_consignment, :record_location, :confirm_lr_form, :confirm_lr, :confirm_lr_form_new, :confirm_lr_new, :fetch_ba_list, :new_additional_lr, :create_additional_lr,
                                                                  :last_five_events, :draft_lr_details, :move_delivery_orders, :edit_shipper, :update_shipper, :close_form, :close, :fetch_ba_list_new,
                                                                  :record_return, :return_update, :split_form, :split, :request_rto_form, :request_rto, :edit_delivery_or_dispatch_date, :update_delivery_or_dispatch_date, :edit_delay_reason,
                                                                  :update_delay_reason, :remove_last_mile_child_lr, :edit_lr_number, :update_lr_number, :map]
  before_action :get_master_consignment,              :only   => [:edit_hold_status, :update_hold_status, :edit_invoice, :invoice_update, :invoice_update_in_ci,
                                                                  :edit_delivery_appointment, :update_delivery_appointment, :master_to_pay_info]
  protect_from_forgery                                :except => [:compute_charge]


  filter_access_to [:new, :ceate, :new_facility_pair, :create_facility_pair, 
                    :record_delivery, :delivery_update], :model => 'Lr'
  #in_place_edit_for :lr, :invoice_number # ideally should not be able to edit after delivery
  #filter_access_to :all, :model => 'Lr'

  # GET /consignments
  def index
    if service_provider?
      @consignments = current_user.consignments(params[:page], :outbound)
    elsif shipper?
      @consignments = current_user.consignments(params[:page])
    end
  end

  def dispatch_form
    @event = build_new_event(@consignment)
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
    render get_new_template(params[:form_type], params[:oc])
  end

  # POST /consignments/create
  # TODO if new_facility_pair method is invoked, we will have to hop a bit, and
  # therefore will loose create_lr flag. Fix it.
  def create
    @consignment = current_company.lrs.build(params[:lr])
    @consignment.calculate_billable_weight(params[:lr])
    if params[:lr].present? && params[:lr].keys.include?("service_id") && @consignment.errors.blank? #debug to figure out the partial submission
      if @consignment.save_with_update_invoice
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @consignment.number, consignment_path(@consignment), "for #{@consignment.shipper_name}")
        if @consignment.outsourced? && !@consignment.is_full_load?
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
        @consignment.attributes = current_company.lrs.build(params[:lr]).attributes #flushing out all default values set by before create/save
        render get_new_template(params[:form_type], params[:oc])
      end
    else
      Rails.logger.info("####### consignments/new: Partial submission");
      flash.now[:error] = "Error occurred in saving. Please check values and resubmit"
      render get_new_template(params[:form_type], params[:oc])
    end
  end

  # GET /consignments/:id
  def show
    @messages = @consignment.all_message_details_for(current_company)
    @child_lrs = @consignment.child_lrs
  end

  # GET /consignments/:id/edit
  def edit
    @lr_contents = @consignment.lr_contents.select { |s| !s.new_record? }
    render_facebox_block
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

  # POST /consignments/:id/event_update
  def event_update
    @event  = @consignment.events.build
    if @event.update_attributes(params[:event])
      flash[:notice] = "Successfully recorded event update."
      redirect_back_or_default(consignment_path(@consignment))
    else
      render :action => 'record_event'
    end
  end

  # GET /consignments/:id/record_delivery
  def record_delivery
    @consignment.delivered_at = Time.current
    @barcoded_items = @consignment.barcoded_items.map { |item| item.received = true; item }
    @lr_contents = @consignment.display_lr_contents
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

  # POST /consignments/:id/delivery_update
  def delivery_update
    type = receipt_or_delivery(@consignment)
    params[:lr][:transport_order_extension_attributes][:id] = nil if params[:lr].present? && params[:lr][:transport_order_extension_attributes].present?
    if @consignment.record_pod_and_update_with_error_handling(params[:lr])
      flash[:notice] = "Successfully recorded #{type}."
      redirect_to consignment_path(@consignment)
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
    if @consignment.record_pickup_and_save(current_user, params[:lr])
      flash[:notice] = "Successfully recorded pickup."
      redirect_to consignment_path(@consignment)
    else
      render :action => 'record_pickup'
    end
  end

  def pickup_attempt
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
    redirect_to consignment_path(get_accessible_consignment(@consignment.id))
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
      @consignment.send(:compute_rate_offline)
      redirect_to new_consignment_path(booking_and_form_type_hash(is_booking))
    else
      render :action => "new_facility_pair"
    end
  end

  def print
    TransportOrder.transaction do 
      outsourced_lr = @consignment.outsourced_lr.presence
      @consignment = outsourced_lr if outsourced_lr.is_a?(Lr)
      @consignment.generate_barcode
      @consignment.increment_print_count!
      print_template_name = @consignment.print_template(current_company)
      render_print(print_template_name, @consignment.print_xml, [@consignment.service_provider_id].compact, @consignment.provided_service_name)
    end
  end

  def email_form
    @email_ids = @consignment.consignor_email
    render_facebox_block
  end

  def email
    if !current_user.has_privilege?('email_lr')
      flash[:error] = "Permission Denied"
    else
      if params[:email_ids].present?
        email_ids = [params[:email_ids]].flatten
        TransportOrder.transaction do
          if SidekiqWorker.is_worker_active?(GeneratePdfSendMailConsignmentWorker)
            Rails.logger.info("consignment-controller---GeneratePdfSendMailConsignmentWorker---")
            GeneratePdfSendMailConsignmentWorker.perform_async(@consignment.id, email_ids, current_company.id, current_user.id, print_format_name, base_template)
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

  def print_picklist
    print_template_name = @consignment.print_picklist_template(current_company)
    render_print(print_template_name, @consignment.picklist_xml, [@consignment.service_provider_id].compact)
  end

  def print_labels
    TransportOrder.transaction do
      outsourced_lr = @consignment.outsourced_lr.presence
      @consignment = outsourced_lr if outsourced_lr.is_a?(Lr)
      @consignment.generate_barcode_for_labels
      @consignment.increment_package_print_count!
      print_template_name = @consignment.print_labels_template(current_company)
      render_print(print_template_name, @consignment.labels_xml, [@consignment.service_provider_id].compact)
    end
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

  def cancel
    respond_to do |format|
      if (params[:type] == 'cancel_delivered_lr' && @consignment.cancel_delivered(params[:lr])) || @consignment.cancel!(params[:lr])
        format.html { flash[:notice] = "Successfully cancelled the consignment."; redirect_to consignment_path(@consignment) }
        format.js 
      else
        flash[:error] = "Failed to cancel the consignment."
        format.html { redirect_to consignment_path(@consignment) }
        format.js { js_redirect_to(request.referer || consignments_path) }
      end
    end
  end

  def close_form
    if @consignment.closeable?
      @use_remote_form = params[:use_remote_form].present? && params[:use_remote_form] == 'false' ? false : true
      render_facebox_block
    else
      flash[:notie] = "Sorry, this consignment can't be closed."
      redirect_to_referer_or_default consignments_path
    end
  end

  def close
    respond_to do |format|
      if @consignment.can_close_consignment? && @consignment.close!(params[:lr])
        format.html { flash[:notice] = "Successfully closed the consignment."; redirect_to consignment_path(@consignment) }
        format.js 
      else
        flash[:error] = "Failed to close the consignment."
        format.html { redirect_to consignment_path(@consignment) }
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
      begin
        if params["child_one"].present? && @consignment.can_split_consignment? && @consignment.split_and_create_child_lrs(params["child_one"], params["loc"], params["wt"], params["vol_wt"])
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
    render_facebox_block
  end

  def update_shipper
    respond_to do |format|
      params[:lr][:extn_attrs] = nil
      if @consignment.update_attributes(params[:lr])
        flash[:notice] = "Successfully updated shipper."
        format.html { redirect_to_referer_or_default consignment_path(@consignment) }
        format.js { js_redirect_to(consignment_path(@consignment)) }
      else
        flash[:error] = "Failed to update the shipper."
        format.html {render :action => :edit_shipper}
      end
    end
  end

  def service_update
    respond_to do |format|
      if @consignment.delivered?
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
      begin
        @consignment.ci_updations(params[:lr])
        flash[:notice] = "Successfully assigned invoice and reference value(s). "
        format.html { redirect_to consignment_path(get_accessible_consignment(@consignment.id)) }
        format.js { js_redirect_to(consignment_path(get_accessible_consignment(@consignment.id))) }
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
        format.html { redirect_to edit_consignment_path(@consignment) }
        format.js
      else
        flash[:error] = "Failed to delete consignment content."
        format.html { redirect_to edit_consignment_path(@consignment) }
        format.js { js_redirect_to(edit_consignment_path(@consignment)) }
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
    @manifest = current_company.manifests.find(params[:manifest_id])
    if @manifest.present? && @manifest.allow_lr_creation?
      [:service_provider_id, :consignor_address_name, :consignee_address_name].each{|k| params[:lr].delete(k) }
      @consignment = current_company.lrs.build(params[:lr])
      if @consignment.create_and_add_to_manifest!(@manifest)
        @consignment.update_invoice_number!
        check_box_based_lr_unload
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @consignment.try(:reload).try(:number), consignment_path(@consignment))
        redirect_to @manifest.allow_lr_creation? ? new_from_manifest_consignments_path(manifest_id: @manifest.id) : manifest_path(@manifest)
      else
        render :action => 'new_from_manifest'
      end
    else
      flash[:error] = "Please choose a valid manifest"
      redirect_to @manifest.present? ? manifest_path(@manifest) : manifests_path
    end
  end

  def track_shipment
    @body_id = 'body-logged-out' if !logged_in?
    @selected_nav_link = "tracking"
    @company_id = params[:company_id]
    number = params[:tracking_code]

    service_provider = ServiceProvider.find_by_id(@company_id) if @company_id.present?
    service_provider = current_company if service_provider.blank? && logged_in? && current_company.is_a?(ServiceProvider)
    @logo_for_company = service_provider if !logged_in? && service_provider.present?

    @consignment = service_provider.find_tracking_consignment(number) if service_provider.present? && number.present?

    if @consignment.present?
      render :action => 'track_show'
    else
      flash.now[:notice] = "No such shipment found." if number.present?
      render :action => 'track_shipment'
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
                   primary_service_provider.present? ? primary_service_provider_id : consignor_company_id
                 elsif payment_mode == Lr::TO_PAY
                   primary_service_provider.present? ? primary_service_provider_id : consignee_company_id
                 else
                   consignor_company_id || consignee_company_id
                 end

    shipper = Company.find(shipper_id) if shipper_id.present?
    @truck_list = if shipper.respond_to?(:subscribed_truck_categories)
                    shipper.subscribed_truck_categories
                  elsif shipper.respond_to?(:serviced_truck_categories)
                    shipper.serviced_truck_categories
                  end
    @truck_list = @truck_list.presence || current_company.serviced_truck_categories

    @shipper_facility = if shipper.present? && consignor_facility_id.present? && consignee_facility_id.present?
                          shipper.facilities.find_by_id(consignor_facility_id) || shipper.facilities.find_by_id(consignee_facility_id)
                        end

    respond_to do |format|
      format.js
    end
  end

  # Algo taken from: LrsController#get_procurement_info
  def edit_secondary_service_provider
    @procurement_request = @consignment.get_or_build_procurement(current_user, create_responses=false)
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
        flash[:notice] = "Invalid tracking# #{lr_params[:secondary_lr_number]}"
        redirect_to edit_secondary_service_provider_consignment_path(@consignment, booking_and_form_type_hash(@consignment.is_booking?))
      end
    else
      flash[:error] = "Please select a service provider"
      redirect_to edit_secondary_service_provider_consignment_path(@consignment)
    end
  end

  def package_labels
    @consignment = Lr.find_by_number(params[:consignment_number]) if params[:consignment_number].present?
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
        total_selected = params[:consignments][:selected].count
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
        if Manifest.find_all_by_service_provider_id_and_number(current_company_id, params[:lr][:manifest_number]).collect{|m| m if m.lane.is_delivery_lane? && m.dispatched?}.flatten.compact.present?
          @consignments = Manifest.find_all_by_service_provider_id_and_number(current_company_id, params[:lr][:manifest_number]).collect{|m| m if (m.lane.is_delivery_lane? && m.dispatched?)}.first.lrs.collect{|l| l if (l.state == "dispatched" && l.serving_facility_at_destination_id == params[:lr][:delivery_branch_id].to_i && l.can_be_delivered?)}.flatten.compact.uniq
        end
      elsif (params[:lr][:service_provider_id].blank? || params[:lr][:dispatch_date].blank?)
        flash[:error] = "Please enter values for Trip # or Service Provider and Dispatch Date"
        consignment_not_touched = true
        redirect_to bulk_record_delivery_criteria_consignments_path
      elsif (params[:lr][:service_provider_id].present? && params[:lr][:dispatch_date].present?)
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
          redirect_to bulk_record_delivery_criteria_consignments_path
        end
      end
    else
      flash[:notice] = "Please enter the proper criteria"
      redirect_to dashboard_path
    end
  end

  def bulk_record_delivery
    unless params[:consignments][:selected].blank?
      @total_selected = params[:consignments][:selected].count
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
        redirect_to bulk_record_delivery_values_consignments_path(:lr => {:delivery_branch_id => params["params"]["lr"]["delivery_branch_id"], :manifest_number => params["params"]["lr"]["manifest_number"], :service_provider_id => params["params"]["lr"]["service_provider_id"], :dispatch_date => params["params"]["lr"]["dispatch_date"]})
      else
        flash[:notice] = "Recorded delivery for #{@success_recd_deli_count} consignments out of #{@total_selected} selected."
        redirect_to bulk_record_delivery_criteria_consignments_path
      end
    end
  end

  def edit_delivered_consignment
    @consignment.delivered_at = Time.current

    @consignment.vehicle_arrived_at_destination_at = Time.current if @consignment.is_full_load
    @barcoded_items = @consignment.barcoded_items.map { |item| item.received = true; item }
    @lr_contents = @consignment.display_lr_contents
    @consignment.temperature = @consignment.delivery_temperature
    render :action => "edit_delivered_consignment"
  end

  def update_edited_consignment
    type = receipt_or_delivery(@consignment)
    if @consignment.update_recorded_delivery(params[:lr])
      flash[:notice] = "Successfully recorded #{type}."
      redirect_to consignment_path(@consignment)
    else
      @lr_contents = merge_lr_content_attrs(@consignment.display_lr_contents, params[:lr])
      render :action => "record_#{type}"
    end
  end

  def record_pod_event_by_scanning
    user_facility = current_user.try(:facility)
    @service_providers_list = current_company.self_and_vendor_list
    @event_types_for_pod_scan = EventMasterRecord.where("entity_type = 'Lr' and name in ('POD_COPY_RECEIVED', 'POD_COPY_RECEIVED_FOR_INVOICING', 'POD_DISPATCH_TO_COMMERCIAL')").select { |em| 
                                current_user.subscribed_creatable_event_types?(em.entity_type, em.name) }.compact.uniq.map { |em| [Event.humanized_for_drop_down(em.name), em.id] }
    if params[:lr].present?
      number = params[:lr][:lr_number]
      service_provider_id = params[:lr][:service_provider_id].try(:to_i)
      service_provider_id = nil unless @service_providers_list.map(&:last).include?(service_provider_id)
      service_provider = (service_provider_id == current_company.id) ? current_company : ServiceProvider.find_by_id(service_provider_id) if service_provider_id.present?
      consignment = service_provider.find_deliverable_consignment_by_number(number) if number.present? && service_provider.present?
      if consignment.blank?
        flash[:notice] = "Enter valid Consignment/LR# Number"
        redirect_to record_pod_event_by_scanning_consignments_path
      elsif consignment.delivered_at.blank?
        flash[:notice] = "Enter Delivered Consignment/LR# Number"
        redirect_to record_pod_event_by_scanning_consignments_path
      elsif params[:lr][:event_master_record_id].blank?
        flash[:notice] = "Select Event Type"
        redirect_to record_pod_event_by_scanning_consignments_path
      else
        if consignment.events.create!(:creator_id => current_user.try(:id),
                                      :event_master_record_id => params[:lr][:event_master_record_id].to_i,
                                      :occurred_at => consignment.delivered_at + 10.seconds,
                                      :location_type => 'event_facility',
                                      :event_location_facility_id => user_facility.try(:id),
                                      :event_location => user_facility.try(:name),
                                      :description => 'Scanned POD')
          flash[:success] = "Successfully Recorded"
        else
          flash[:notice] = "Please enter the proper data"
          redirect_to dashboard_path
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
    lr = Lr.find(params['id']).present? ? Lr.find(params['id']) : nil
    unloaded_at_facility = Facility.find(params['lr']['unloaded_at_facility_id'])
    unload_time = Time.zone.parse(params['lr']['unload_date_and_time'])
    begin
      lr.record_location_for_lr(unloaded_at_facility, current_user, unload_time)
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
    end
    redirect_to consignment_path(get_accessible_consignment(lr.id))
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
        @truck_category_id = params['truck_category_id'].presence.try(:to_i) || @consignment.truck_category_id || current_company.serviced_truck_categories.try(:first).try(:truck_category_id) if @ftl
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
    TransportOrder.transaction do
      begin
        @consignment.confirm_lr_new_transaction(params['lr'])
        check_box_based_lr_unload
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @consignment.try(:reload).try(:number), consignment_path(@consignment))
        active_manifest = @pickup_manifest.present? ? @pickup_manifest : @consignment.active_delivery_manifest
        redirect_to active_manifest.present? ? manifest_path(active_manifest) : consignments_path
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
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
    @lr, @manifest_id, @service_providers = @consignment.dup, params[:manifest_id], []
    @lr.build_lr_contents
    @lr_contents = @lr.lr_contents.select { |s| s.product_name.present? }
  end

  def create_additional_lr
    @lr = @consignment.dup
    TransportOrder.transaction do
      begin
        @lr.confirm_lr_new_transaction(params['lr'])
        pickup_manifest = @lr.confirmed? ? @consignment.active_pickup_manifest : nil
        if pickup_manifest.present?
          pickup_manifest.add_lrs([@lr.id], pickup_manifest.origin_facility)
          pickup_manifest.unload_lrs([@lr], pickup_manifest.final_destination_facility, current_user) if params[:can_unload] == "true"
        end
        flash[:notice] = create_safe_text_with_link("Successfully created consignment", @lr.try(:reload).try(:number), consignment_path(@lr))
        redirect_to pickup_manifest.present? ? manifest_path(pickup_manifest) : consignments_path
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        @service_providers = @lr.outsourced? ? current_company.valid_vendor_list_for(@lr.get_or_build_procurement(current_user, create_responses=false)) : []
        render :action => 'new_additional_lr'
      end
    end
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
        if (@consignment.lr_contents.count == params['delivery_order'].count)
          redirect_to confirm_lr_form_consignment_path(@consignment)
        elsif params['delivery_order'].present?
          new_draft_lr = @consignment.draft_split_lr_creation(params['delivery_order'])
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
    date, slot = params[:delivery_appointment].present? && params[:delivery_appointment][:slot].split(', ')
    respond_to do |format|
      if date.present? && slot.present? && @consignment.update_delivery_slot!({appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i})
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
    render_facebox_block
  end

  def cod_payment_form
    @consignment = Lr.find_by_id(params[:id])
    @consignment.build_cod_payment if @consignment.try(:cod_payment).blank?
    render_facebox_block
  end

  def cod_payment
    @consignment = Lr.find_by_id(params[:id])
    if @consignment.update_attributes(params[:lr])
      flash[:notice] = "Successfully recorded COD Amount."
      redirect_to params[:return_url].present? ? params[:return_url] : consignment_path(@consignment)
    else
      flash[:error] = @consignment.errors.full_messages.safe_join_for_html('<br/>')
      render :action => 'cod_payment_form'
    end
  end

 protected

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

  def get_consignment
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
    @pickup_manifest.unload_lrs([@consignment], @pickup_manifest.final_destination_facility, current_user) if @pickup_manifest.present? && params[:can_unload] == "true"
  end
end
