# == Schema Information
#
# Table name: transport_orders
#
#  id                                   :integer          not null, primary key
#  number                               :string(50)
#  is_full_load                         :boolean
#  notes                                :text
#  response_id                          :integer
#  service_provider_pickup_contact_id   :integer
#  service_provider_delivery_contact_id :integer
#  vehicle_id                           :integer
#  driver1_id                           :integer
#  driver2_id                           :integer
#  loading_supervisor_id                :integer
#  pickup_reported_by                   :string(100)
#  vehicle_arrived_at                   :datetime
#  loading_finished_at                  :datetime
#  pickup_notes                         :text
#  pickup_location                      :string(100)
#  delivered_by_driver_id               :integer
#  delivered_by_vehicle_id              :integer
#  delivered_at_location                :string(100)
#  is_damaged                           :boolean
#  is_shortage                          :boolean
#  delivery_notes                       :text
#  delivered_to_contact_name            :string(100)
#  delivery_reported_by                 :string(100)
#  delivered_at                         :datetime
#  vehicle_arrived_at_destination_at    :datetime
#  creator_id                           :integer
#  updater_id                           :integer
#  created_at                           :datetime
#  updated_at                           :datetime
#  request_id                           :integer
#  state                                :string(20)
#  consignor_address_id                 :integer
#  consignee_address_id                 :integer
#  is_pickup_from_door                  :boolean
#  is_drop_to_door                      :boolean
#  weight                               :decimal(12, 3)
#  weight_measure                       :string(255)
#  payment_mode                         :string(255)
#  truck_category_id                    :integer
#  serving_facility_at_origin_id        :integer
#  serving_facility_at_destination_id   :integer
#  base_charge                          :decimal(12, 3)
#  gc_or_lr_charge                      :decimal(12, 3)
#  service_charge                       :decimal(12, 3)
#  total_charge                         :decimal(12, 3)
#  service_provider_id                  :integer
#  distance                             :decimal(12, 3)
#  consignor_company_id                 :integer
#  consignor_company_name               :string(150)
#  consignor_address_line1              :string(255)
#  consignor_address_line2              :string(255)
#  consignor_city                       :string(50)
#  consignor_state                      :string(50)
#  consignor_pin                        :string(8)
#  consignor_name                       :string(100)
#  consignor_email                      :string(50)
#  consignor_phone                      :string(20)
#  consignee_company_id                 :integer
#  consignee_company_name               :string(150)
#  consignee_address_line1              :string(255)
#  consignee_address_line2              :string(255)
#  consignee_city                       :string(50)
#  consignee_state                      :string(50)
#  consignee_pin                        :string(8)
#  consignee_name                       :string(100)
#  consignee_email                      :string(50)
#  consignee_phone                      :string(20)
#  shipper_id                           :integer
#  consignor_address_line3              :string(255)
#  consignee_address_line3              :string(255)
#  is_pickup_recorded                   :boolean
#  creator_shipper_facility_id          :integer
#  service_name                         :string(20)
#  provided_service_option_id           :integer
#  invoice_number                       :string(1000)
#  type                                 :string(20)
#  fleet_owner                          :string(50)
#  fleet_owner_contact                  :string(100)
#  number_of_stops                      :integer
#  dispatch_date                        :datetime
#  due_date                             :datetime
#  reason_for_canceling                 :integer
#  reason_for_canceling_additional_text :string(255)
#  ready_for_pickup_at                  :datetime
#  original_eta                         :datetime
#  service_id                           :integer
#  consignment_value                    :decimal(12, 3)
#  rating_rule_id                       :integer
#  contract_id                          :integer
#  is_rate_copied_from_response         :boolean
#  invoice_id                           :integer
#  lane_id                              :integer
#  current_location_facility_id         :integer
#  volume                               :decimal(12, 3)
#  weight_per_cft                       :decimal(12, 3)
#  mediator_id                          :integer
#  number_of_pieces                     :string(20)
#  lr_contents_count                    :integer          default(0)
#  is_secondary                         :boolean          default(FALSE)
#  current_eta                          :datetime
#  tracking_hash                        :string(21)
#  seal_number                          :string(20)
#  seal_broken                          :boolean
#  parent_lr_id                         :integer
#  receiving_dock_location              :string(255)
#  shipping_dock_location               :string(255)
#  from_challan_id                      :integer
#  weight_updated_manually              :boolean
#  pending_charge_updates               :boolean
#  service_lane_id                      :integer
#  last_known_transit_point_id          :integer
#  advance_hire_percentage              :decimal(12, 3)
#  consignee_country_code               :string(2)
#  consigonor_country_code              :string(2)
#  ref1                                 :string(255)
#  ref2                                 :string(255)
#  pickup_expected_at                   :datetime
#  reason_for_delay                     :integer
#  reason_for_delay_text                :string(255)
#  volumetric_weight_input              :decimal(12, 3)
#  volumetric_weight_input_measure      :string(255)
#  attached_vehicle_id                  :integer
#  distance_ran                         :decimal(12, 3)
#  odometer_start                       :decimal(12, 3)
#  odometer_end                         :decimal(12, 3)
#  extra_hours                          :decimal(12, 3)
#  outsourced_from_lr_id                :integer
#  print_count                          :integer          default(0)
#  package_print_count                  :integer          default(0)
#  reason_for_delay_code_id             :integer
#  last_event_at                        :datetime
#  attached_vehicle_order_id            :integer
#  extn_attrs                           :binary(16777215)
#  archive                              :boolean          default(FALSE)
#  is_closed                            :boolean
#  volume_measure                       :string(10)
#
# Indexes
#
#  idx_transport_orders_on_sp_current_location               (service_provider_id,current_location_facility_id)
#  index_transport_orders_on_consignee_address_id            (consignee_address_id)
#  index_transport_orders_on_consignor_address_id            (consignor_address_id)
#  index_transport_orders_on_consignor_company_id            (consignor_company_id)
#  index_transport_orders_on_invoice_id                      (invoice_id)
#  index_transport_orders_on_invoice_number                  (invoice_number)
#  index_transport_orders_on_parent_lr_id                    (parent_lr_id)
#  index_transport_orders_on_request_id                      (request_id)
#  index_transport_orders_on_service_provider_id_and_number  (service_provider_id,number)
#  index_transport_orders_on_shipper_id_and_number           (shipper_id,number)
#  index_transport_orders_on_tracking_hash                   (tracking_hash)
#

class ChallansController < DesktopController
  before_action :login_required
  before_action :only => [:show, :print, :new, :create, :new_challan_now, :create_challan_now, :trip_details] {|c| c.authorize_filter(:view_challan_tab) }
  before_action :only => [:create_lr, :create_trip_lr] {|c| c.authorize_filter(:create_consignment_from_challan) }
  before_action :set_menu_to_bookings
  before_action :set_menu_to_challans, :only => [:list_lrs]
  before_action :get_procurement_request, :only => [:create_challan_now]
  before_action :get_response,     :except => [:new_challan_now, :create_challan_now, :fetch_ba_truck_category_list, :modify_avo, :update_avo,
                                               :search_avo,:service_provider_is_broker,:validate_truck_category, :dispatch_form, :dispatch_update, :edit_invoice, :update_invoice]
  before_action :service_provider_login_required,     :only => [:print]
  before_action :service_provider_login_required,     :only => [:print, :dispatch_form, :dispatch_update, :record_pickup_form, :record_pickup_update, :edit_invoice, :update_invoice]
  before_action :get_document,     :only => [:print, :show, :create_lr, :create_trip_lr, :trip_details, :edit_gps_id, :update_gps_id, :schedule,
                                             :fetch_attached_vehicles, :attach_to_attached_vehicle, :edit_ba, :update_ba, :list_lrs, :edit_vehicle, :edit_payment_mode, :update_payment_mode,
                                             :update_vehicle, :modify_avo, :search_avo, :update_avo, :check_consent, :email_form, :email, :dispatch_form, :dispatch_update, :add_lr, :add_lr_form, :edit_pan_number, :update_pan_number]
  before_action :get_requestable,  :only => [:new_challan_now, :fetch_ba_truck_category_list, :edit_invoice]
  before_action :only => [:fetch_ba_truck_category_list] {|c| c.authorize_filter(nil, skip_check=true)}

  def new
    begin
      if @response.service_provider_on_hold?
        flash[:error] = 'ServiceProvider on hold please select different'
        redirect_to_referer_or_default(bookings_quotes_path)
      elsif @requestable.is_a?(Request) && @procurement_request.challans.blank? && @procurement_request.number_of_trucks_required > 1 && params[:procurement_request].try(:[], :number_of_trucks_required).to_i > @procurement_request.number_of_trucks_required
        flash[:error] = 'No of trucks cannot be more than Pending Vehicle to book.'
        redirect_to_referer_or_default(bookings_quotes_path)
      elsif @requestable.is_a?(Request) && @procurement_request.challans.blank? && @procurement_request.number_of_trucks_required > 1 && @procurement_request.spot_authorization_required? && !@procurement_request.market_vehicle_auths.present? 
        @procurement_request.book(@response)
        unless @selected_vehicle.present?
          rnotr = params[:procurement_request].try(:[], :number_of_trucks_required).to_i
          if @requestable.is_a?(Request)
            @requestable.create_pr_for_multiple_vendor(@procurement_request,rnotr,current_user)
          end
        end
        redirect_to new_market_vehicle_auth_path(request_id: @procurement_request.id, response_id: @response.id)
      elsif @selected_vehicle.present? || @procurement_request.book(@response)
        unless @selected_vehicle.present?
        #   rnotr = 1
        #   @requestable.create_pr_for_av_multiple_vendor(@procurement_request,rnotr,current_user) if @requestable.is_a?(Request)
        # else
          rnotr = params[:procurement_request].try(:[], :number_of_trucks_required).to_i
          if @requestable.is_a?(Request)
            @requestable.create_pr_for_multiple_vendor(@procurement_request,rnotr,current_user)
            if @procurement_request.try(:requester_id) == current_company_id || @procurement_request.try(:service_provider_id) == current_company_id
              redirect_to(bookings_quotes_path) if rnotr != 0
            else
              redirect_to quotes_path
            end
          end
        end
        company   = params[:from_ba] ? @response.shipper : current_company
        @document = company.build_document_from_procurement_response(@response)
        @document.build_transport_order_extension
        if @procurement_request.is_ftl? && @response.service_provider.shipx_customer? && !@requestable.is_a?(Quote)
          @document.save
          if @requestable.is_a?(Lr)
            redirect_to consignment_path(@requestable)
          elsif @requestable.is_a?(Manifest)
            redirect_to manifest_path(@requestable)
          end
        end
      else
        flash[:error] = 'Sorry could not book due to error.'
        redirect_to_referer_or_default(bookings_quotes_path)
      end

    rescue ShipxException => exception
      if exception.culprit == "QuoteDoubleBookingException"
        flash[:error] = "This request was already booked with another service provider."
        redirect_to bookings_quotes_path
      else
        raise exception
      end
    end

  end

  def edit_payment_mode
    render_facebox_block
  end

  def update_payment_mode
    _payment_mode = params[:challan][:payment_mode] if params[:challan].present?
    _payment_mode = params[:vehicle_order][:payment_mode] if !_payment_mode.present? && params[:vehicle_order].present?
    _payment_mode = params[:lr][:payment_mode] if !_payment_mode.present? && params[:lr].present? ## Outsourced Lr challan
    _reason_code = params[:consignment_edit_reason_type]
    _reason_notes = params[:reason_notes]
    unless _payment_mode.present? && TransportOrder::PAYMENT_MODE.include?(_payment_mode)
      flash[:error] = "Unknown Payment Mode"
      redirect_to procurement_challan_path(@response.id, @document.id)
      return
    end
    if @document.present? && @document.change_payment_mode!(_payment_mode, _reason_code, _reason_notes,current_user)
      flash[:notice] = "Successfully updated Payment Mode. It may take few minutes to update charges"
    else
      flash[:error] = @document.errors.present? ? @document.errors.full_messages.join(",") : "Cannot update Payment Mode"
    end
    redirect_to procurement_challan_path(@response.id, @document.id)
  end

  def create
    if @selected_vehicle.present?
      @procurement_request.book(@response)
    end

    company   = params[:from_ba] ? @response.shipper : current_company

    if params[:document_type].present? && params[:document_type] == 'lr'
      @document = company.outgoing_lrs.build(params[:lr])
    elsif params[:document_type].present? && params[:document_type] == 'vehicle_order'
      @document = company.vehicle_orders.build(params[:vehicle_order])
    else
      @document = company.challans.build(params[:challan])
    end
    if @document.create_and_propagate
      if params[:dispatch_flag].present?
        begin
          @document.dispatch_requestable(current_company, nil, params[:dispatch_date])
        rescue Exception => e
          @document.errors.add(:base, e.message)
        end
      end
      if @selected_vehicle.present?
         rnotr = 1
         @requestable.create_pr_for_av_multiple_vendor(@procurement_request,rnotr,current_user) if @requestable.is_a?(Request)
      end
      if @requestable.is_a?(Request) && @requestable.number_of_trucks_required > 1 && !params[:from_ba]
          redirect_to bookings_quotes_path(@document.requestable)
      else
      redirect_to requestable_path(@document.requestable, dashboard_quotes_path)
      end
    else
      begin
      @document.create_and_propagate!
      redirect_to requestable_path(@document.requestable, dashboard_quotes_path)
      rescue Exception => e
        flash.now[:error] = e.message
        render :action => 'new'
      end
    end
  end

  def new_challan_now
    if @requestable.is_a?(Manifest) || @requestable.is_a?(Lr)
      @procurement_request = @requestable.procurement_request
    elsif @requestable.is_a?(Quote)
      @procurement_request = @requestable.procurement_requests.compact.uniq
      @manifest = Manifest.find_by_id(params[:trip_id].to_i) if params[:trip_id].present?
      @procurement_request = @manifest.present? ? @procurement_request.last : @procurement_request.first
    elsif @requestable.is_a?(VehicleOrder)
      @procurement_request = @requestable.procurement_request
    end

    if @procurement_request.try(:requires_reprocurement?) && !@manifest.present?
      @procurement_request.destroy
      @procurement_request = nil
      @requestable.reload
    end

    @procurement_request = @requestable.build_new_procurement_request if @procurement_request.blank?

    @procurement_request.can_request_create_responses = false
    @procurement_request.current_user = current_user
    @procurement_request.status = Quote::PROCESSED
    if @requestable.class.base_class.name == 'Manifest' && @requestable.truck_category_id.to_i.zero? &&
             (@requestable.service_option.blank? || @requestable.service_option.service.is_full_load)
      store_location
      flash[:error] = 'Please assign a vehicle type first.'
      redirect_to edit_manifest_path(@requestable)
    elsif !(@procurement_request && @procurement_request.save)
      flash[:error] = "Sorry, could not create procurement request."
      redirect_to @requestable
    end

    @document = @procurement_request.is_full_load? ? current_company.challans.new : current_company.outgoing_lrs.new
    if @procurement_request.try(:requestable).is_a?(Quote)
      @document.request_id = @procurement_request.id
      @document.all_documents_for_quote_created = @procurement_request.requestable.last_document_for_request?
    end
    @procurement_request.initialize_permissions if  @procurement_request.is_a?(Quote)
    @procurement_request.save  if @procurement_request.is_a?(Quote)
    @document.build_transport_order_extension
  end

  def create_challan_now

    if params[:document_type] == 'lr' && params[:lr].present?
      attrs = params[:lr]
    elsif params[:document_type] == 'challan' && params[:challan].present?
      attrs = params[:challan]
    end
    service_provider = ServiceProvider.find_by_id(attrs[:service_provider_id])

    exception, requestable = false, @procurement_request.requestable
    cond = requestable.is_a?(Lr) ? (requestable.canceled? || requestable.lost? || requestable.unclaimed?) : false
    unless cond
    begin
      Quote.transaction do
        response = @procurement_request.book_response_now(service_provider)
        @document = current_company.build_document_from_procurement_response(response)
        @document.assign_attributes(attrs)
        @document.create_and_propagate!
        manifest = Manifest.find_by_id(params[:trip_id].to_i) if params[:trip_id].present?
        if manifest.present?
          manifest.update_attributes!(from_challan_id: @document.id)
          requestable = manifest
        end
      end
    rescue Exception => ex
      flash[:error] = ex.message.presence || "Could not create challan"
      exception = true
    end
    else
      flash[:error] = "#{requestable.try(:number)} is canceled status"
    end

    if requestable.present? && !exception
      redirect_to requestable_path(requestable, dashboard_quotes_path)
    else
      @document.blank? ? redirect_to_referer_or_default(dashboard_quotes_path) : render(action: 'new_challan_now')
    end
  end

  def fetch_ba_truck_category_list
    @truck_list = ServiceProvider.find_by_id(params[:service_provider_id]).try(:truck_category_list).presence || current_company.truck_category_list
  end

  def record_pickup_form
    company   =  @response.shipper
    @document = company.build_document_from_procurement_response(@response)
    @document.build_transport_order_extension
    @requestable = @procurement_request.try(:requestable)
  end

  def record_pickup_update
      company   =  @response.shipper
    if params[:document_type].present? && params[:document_type] == 'lr'
       lr_attrs = params[:lr].except(:lr)
       attrs = params[:lr][:lr]
       @document = company.outgoing_lrs.build(attrs)
    elsif params[:document_type].present? && params[:document_type] == 'challan'
       lr_attrs = params[:lr].except(:challan)
       attrs = params[:lr][:challan]
       @document = company.challans.build(attrs)
    end

    begin
      document = @procurement_request.record_pickup(attrs, lr_attrs)
    rescue Exception => e
      flash[:error] = e.message
      render :action => 'record_pickup_form', :procurement_id => @response.try(:id), :from_ba => true
      return
    end

    if document.present?
      if params[:dispatch_flag].present?
        begin
          document.dispatch_requestable(current_company, nil, params[:dispatch_date])
        rescue Exception => e
          document.errors.add(:base, e.message)
        end
        if document.is_a?(Lr)
          flash[:error] = document.errors.full_messages.join(",")
          redirect_to consignment_path(document)
        else
          redirect_to requestable_path(document.requestable, dashboard_quotes_path)
        end
      else
          redirect_to booked_responses_quotes_path
      end
    end
   end

  def edit_invoice
    @consignment = @requestable.master_lr if @requestable.is_a?(Lr)
    render_facebox_block
  end

  def update_invoice
    @consignment = Lr.where(id: params[:id]).last
    respond_to do |format|
      begin
        @consignment.ci_updations(params[:lr], current_user)
        flash[:notice] = "Successfully assigned invoice and reference value(s). "
        format.html { redirect_to record_pickup_form_path(:procurement_id => @consignment.booked_procurement_response.try(:id), from_ba: true) }
      rescue Exception => e
        flash[:error] = e.to_s
        format.html {render :action => :edit_invoice}
      end
    end
  end

  def show
    @messages = @document.all_message_details_for(current_company)
    @consignments = @document.is_a?(Challan) ? @document.fetch_lrs : []
    @credit_or_debit_notes = @document.credit_or_debit_notes
    @supplementary_service_orders = @document.supplementary_service_orders.select{|so| !so.is_credit_debit_service?}
  end

  def print
    if !@document.extn_can_print
      flash[:error] = "Unable to print challan"
      redirect_to procurement_challan_path(@response.id, @document.id)
    else
    print_template_name = @document.print_template(current_company)
    @document.increment_print_count!
    render_print(print_template_name, @document.print_xml, [@document.requestable.try(:shipper_id), @document.service_provider_id, @document.shipper_id].compact)
    end
  end

  def create_lr
    quote = @document.request.requestable if @document.can_create_lr?
    if quote
      redirect_to new_quote_lr_path(quote, :challan_id => @document.id)
    else
      flash[:error] = 'Sorry cannot create a consignment'
      redirect_to_referer_or_default(bookings_quotes_path)
    end
  end

  def create_trip_lr
    quote = @document.request.requestable if @document.can_create_trip_lr?
    lane = Manifest.where(from_challan_id: @document.id).map(&:lane).compact.first
    if lane.blank?
      lr = Lr.where(from_challan_id: @document.id).uncanceled.first
      lane = @document.find_lane_by_lrs(lr) if lr.present?
    end
    if quote
      redirect_to new_quote_lr_path(quote, :challan_id => @document.id, :lane_id =>lane.try(:id))
    else
      redirect_to_referer_or_default(bookings_quotes_path)
    end
  end

  def add_lr
    @lr = Lr.find_by_id(params[:lr_id]) if params[:lr_id].present?
    unload_facility_id = params[:manifest].present? && params[:manifest][:unloaded_at_facility_id] || nil
    begin
      if !@document.can_create_lr? && !@document.can_create_trip_lr?
        flash[:error] = "Cannot add LRs to the challan-trip"
      elsif @lr.present? && @document.add_lr_to_trip(@lr, current_user)
        flash[:notice] = "Successfully Lr is added"
      else
        flash[:error] = 'Unable to add Lr.'
      end
    rescue Exception => e
      flash[:error] = "#{e.message}"
    end
    redirect_to add_lr_form_procurement_challan_path(@response.id, @document.id)
  end

  def add_lr_form
    return nil unless params[:lr_number]
    if params[:lr_number].present?
      @lr = @document.find_force_eligible_lr_with_error_handling(params[:lr_number], current_user)
      if @lr.present?
        flash[:notice] = nil
      else
        flash[:notice] = @document.errors.present? ? @document.errors.full_messages.join(",") : "Enter valid LR Number"
      end
    else
      flash[:notice] = "Enter LR Number"
    end
  end

  def trip_details
    @document.build_transport_order_extension if @document && @document.try(:transport_order_extension).blank?

    if request.put? && @document.update_attributes(params[:challan])
      flash[:notice] = "Trip details recorded, Distance recompute may take some time, please check later"
      redirect_to procurement_challan_path(@response.id, @document.id)
    else
      @disable_update = !@document.allow_attached_vehicle_odometer_and_hours_update?
      render_facebox_block
    end
  end

  def schedule
    render_facebox_block
  end

  def edit_gps_id
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def edit_pan_number
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update_gps_id
    if @document.update_gps_device_id(params[:challan][:attr_gps_device_id])
      flash[:notice] = "Successfully update GPS Device ID"
    else
      flash[:error] = "Could not update GPS Device ID"
    end
    redirect_to procurement_challan_path(@response.id, @document.id)
  end

  def update_pan_number
    old_pan_number = @document.try(:transport_order_extension).try(:vendor_pan_number)
    if @document.update_attributes(params[:challan])
       @document.create_pan_number_change_event(old_pan_number)
      flash[:notice] = "PAN Number updated Successfully."
    else
      flash[:error]  = "Could not update PAN Number"
    end
    redirect_to procurement_challan_path(@response.id, @document.id)
  end

  def check_consent
    if @document.consent_implemented?
      if SidekiqWorker.is_worker_active?(TriggerConsentRequestWorker)
        Rails.logger.info("challan---TriggerConsentRequestWorker---")
        TriggerConsentRequestWorker.perform_async(
          @document.class.name,
          @document.id,
          true
        )
        Rails.logger.info("challan---trigger_consent_request async---")
      else
        @document.send_later(:trigger_consent_request, true)
      end      
      flash[:notice] = "Consent Check Request Sent Successfully"
    else
      flash[:error] = "Could not check Consent"
    end
    redirect_to procurement_challan_path(@response.id, @document.id)
  end


  def fetch_attached_vehicles
    @attached_vehicle  = @document.attached_vehicle
    @attached_vehicles = @document.challan_attached_vehicle_list
  end

  def attach_to_attached_vehicle
    if @document.attach_to_attached_vehicle(params[:leased_vehicle_id])
      flash[:notice] = "Successfully Attach to #{@selected_vehicle.try(:number)}"
    else
      flash[:error] = "Could not attach to Attached Vehicle"
    end
    redirect_to procurement_challan_path(@response.id, @document.id)
  end

  def edit_ba
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update_ba
    sp_id = @document.is_a?(Challan) ? params[:challan][:service_provider_id] : params[:lr][:service_provider_id]
    begin
      if @document.update_service_provider(sp_id)
        flash[:notice] = "Successfully updated BA details"
      else
        if @document.errors.present?
          flash[:error] = @document.errors.full_messages.join(",")
        else
          flash[:error] = "Could not update BA details"
        end
      end
    rescue ShipxException => exception
      flash[:error] = "#{exception}"
    end
    redirect_to procurement_challan_path(@response.id, @document.id)
  end

  def edit_vehicle
  end

  def update_vehicle
    if @document.update_vehicle_number(params[:new_vehicle], params[:challan][:truck_category_id],params[:challan][:driver1_id])
      flash[:notice] = "Successfully updated Vehicle Number"
    else
      if @document.errors.present?
        flash[:error] = @document.errors.full_messages.join(",")
      else
        flash[:error] = "Enter correct vehicle number or driver information."
      end
    end
    redirect_to procurement_challan_path(@response.id, @document.id)
  end

  def list_lrs
    @consignments = @document.fetch_lrs
  end

  def modify_avo
    render_facebox_block
  end

  def search_avo
    _vehicle_or_name     = Vehicle.find_by_registration_number(params[:vehicle_number]).presence || params[:vehicle_number]
    @action_side = params[:action_side]

    shipper_ids   = @document.requestable.is_a?(Lr) ? [@document.requestable.shipper_id] : @document.requestable.shipper_ids

    if _vehicle_or_name.present?
      @avos = @document.fetch_avos_for(_vehicle_or_name, @action_side, @current_company.try(:id), @document.service_provider_id, shipper_ids, duration_in_months=6)
    else
      flash[:error] = "Vehicle Not found. Please check"
    end
    render :action => 'modify_avo', type: params[:type]
  end

  def update_avo
    _action_side = params[:action_side] == Challan::BUY_SIDE && params[:apply_sell_side] == 'true' ? Challan::BOTH_SIDE : params[:action_side]
    if @document.update_avo!(params[:action_type], _action_side, params[:avo_id].to_i)
      flash[:notice] = "Attached Vehicle Order updated Successfully"
    else
      flash[:error]  = "Update failed "
    end
    redirect_to procurement_challan_path(@document.response.try(:id), @document.id)
  end

  def email_form
    @email_ids = @document.service_provider.try(:primary_user).try(:email)
    render_facebox_block
  end

  def dispatch_form
    @event = build_new_event(@document)
    @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@document.class.name, Event::DISPATCHED).try(:id)
    render_facebox_block
  end

  def dispatch_update
    if @document.can_be_dispatched_by_ba?(current_company)
        _requestable = @document.requestable_for_billing
        _event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(_requestable.class.name, Event::DISPATCHED).try(:id)
        params[:event][:event_master_record_id] = _event_master_record_id
        begin
          @document.dispatch_requestable(current_company, params[:event])
          if params[:from_lr]
          redirect_to consignment_path(@document)
          else
          redirect_to procurement_challan_path(@document.response, @document)
          end
        rescue Exception => e
          @event = @document.events.new(params[:event])
          @event.errors.add(:base, e.message)
          render :action => 'dispatch_form', :id => @document.id
        end
    else
        flash[:error] = "Unable to dispatch."
        redirect_to procurement_challan_path(@document.response, @document)
    end
  end

  def email
    if !current_user.has_privilege?('email_challan')
      flash[:error] = "Permission Denied"
    else
      if params[:email_ids].present?
        email_ids = [params[:email_ids]].flatten
        TransportOrder.transaction do
          if SidekiqWorker.is_worker_active?(GeneratePdfSendMailChallanWorker)
            Rails.logger.info("challan-controller---GeneratePdfSendMailWorker---")
            GeneratePdfSendMailChallanWorker.perform_async(@document.class.name, @document.id, email_ids, current_company.id, current_user.id)
          else
            Rails.logger.info("challan-controller---delayed-job---")
            @document.delay.generate_pdf_and_send_email(email_ids, current_company, current_user)
          end
        end
        flash[:notice] = "Job was successfully submitted to send email"
      else
        flash[:error] = "Please provide email id"
      end
    end
    redirect_to procurement_challan_path(@document.try(:response), @document)
  end

  def service_provider_is_broker
    is_broker = Company.where(id: params["c_id"]).last.try(:is_broker?)
    render :json=> { data: is_broker  }
  end

  def validate_truck_category
    truck_category_id = params["truck_category_id"]
    vehicle = Vehicle.where(registration_number: params["vehicle_number"]).last if params["vehicle_number"].present?
    is_same_truck = !vehicle.present? ? true : truck_category_id.present? ? vehicle.truck_category_id == truck_category_id.to_i : true
    render :json=> {same_truck_category: is_same_truck }
  end

  protected

  def get_procurement_request
    requestable = params[:challan].present? ? params[:challan] : params[:lr]
    if requestable.present? && requestable[:service_provider_id].present?
      @procurement_request = Quote.find(requestable[:request_id])
      @requestable = @procurement_request.requestable
    else
      flash[:error] = "Please select the Transporter"
      redirect_to_referer_or_default(bookings_quotes_path)
    end
  end

  def get_response
    @response             = QuoteServiceProviderResponse.find(params[:procurement_id])
    @selected_vehicle     = Vehicle.find_by_registration_number(params[:selected_vehicle]) if params[:selected_vehicle].present?
    @procurement_request  = @response.request # hack, ideally should be stored in challan
    c_id                  = current_company_id
    if @procurement_request.manageable?(c_id) || @response.manageable?(c_id) || @procurement_request.try(:challan).try(:service_provider_id) == c_id
      @requestable = @procurement_request.requestable # hack, ideally should be stored in challan
    else
      render "#{Rails.root.to_s}/public/404.html"
    end
  end

  def get_document
    @document = current_company.challans.find_by_id(params[:id]) || current_company.outgoing_lrs.find_by_id(params[:id])
    if @document.blank? && current_company.is_a?(ServiceProvider)
      @document = current_company.incoming_challans.find_by_id(params[:id]) || current_company.lrs.find_by_id(params[:id])
    end
    if @document.blank?
      flash[:error] = "Sorry, no such page found."
      redirect_to_referer_or_default(bookings_quotes_path)
    end
  end

  def requestable_path(requestable, default_path)
    if params[:from_ba] && @document.errors.present?
      flash[:error] = "Unable to dispatch, " + @document.errors.full_messages.join(",")
      procurement_challan_path(@document.response, @document)
    elsif params[:from_ba]
      booked_responses_quotes_path
    elsif requestable.is_a?(Manifest)
      manifest_path(requestable)
    elsif requestable.is_a?(Lr)
      consignment_path(requestable)
    elsif requestable.is_a?(VehicleOrder)
      procurement_challan_path(requestable.response.id, requestable.id)
    else
      default_path
    end
  end

  def get_requestable
    requestable_type = params[:requestable_type]
    # requestable_type.present? && requestable_type.downcase!
    unless REQUESTABLE_MODELS.include?(requestable_type)
      flash[:error] = "Sorry, it's not a valid url."
      redirect_back_or_default('/')
    else
      requestable_id = params[:requestable_id]
      # Note: using eval here, so be very careful..
      model = eval requestable_type.camelize
      @requestable = model.find(requestable_id)
    end
  end

  def set_menu_to_challans
    if shipper?
      set_menu_to_quotes
    else
      super
    end
  end

end
