# == Schema Information
#
# Table name: manifests
#
#  id                             :integer          not null, primary key
#  number                         :string(25)
#  vehicle_number                 :string(15)
#  string                         :string(15)
#  origin_facility_id             :integer
#  final_destination_facility_id  :integer
#  service_provider_id            :integer
#  status                         :string(15)
#  creator_id                     :integer
#  updater_id                     :integer
#  created_at                     :datetime
#  updated_at                     :datetime
#  is_delivery_to_customer        :boolean          default(FALSE)
#  truck_category_id              :integer
#  trip_distance                  :integer
#  demo_is_vhc_generated          :boolean          default(FALSE)
#  destination_vendor_facility_id :integer
#  destination_vendor_id          :integer
#  lane_id                        :integer
#  manifest_date                  :datetime
#  service_option_id              :integer
#  delivery_user_id               :integer
#  trip_order_id                  :integer
#  last_event_at                  :datetime
#  last_event_type                :string(255)
#  last_event_description         :string(255)
#  first_dispatch_date            :datetime
#  from_challan_id                :integer
#  reference_number               :string(255)
#  notes                          :string(255)
#
# Indexes
#
#  idx_manifests_on_sp_status_lane_id                 (service_provider_id,status,lane_id)
#  index_manifests_on_service_provider_id_and_number  (service_provider_id,number)
#

class ManifestsController < DesktopController
  before_action :service_provider_login_required
  before_action :only => [:index, :show, :edit, :update, :cancel, :update_manifest, :unload, :unloading_sheet_print,
                          :trip_print, :form_19_print, :search, :from_remove_lrs, :remove_lrs, :dispatch_form, :dispatch_update,
                          :loading_sheet_print, :old_lr_sort, :lr_sort, :record_lr_scanning, :record_complete_scan_for_manifest_stop, :manifest_print, :picklist_print, :eway_bills_details_print, :unload_summary_print, :fetch_summary_data] {|c| c.authorize_filter(:manage_manifests) }
  before_action :only => [:force_add_lr] {|c| c.authorize_filter(:can_force_add_consignment_to_manifest) }
  before_action :only => [:new, :create] {|c| c.authorize_filter(:can_create_trip) }
  before_action :only => [:confirm_before_dispatch, :un_confirm_before_dispatch ] {|c| c.authorize_filter(:confirm_manifest_before_dispatch) }
  before_action :only => [:confirm_draft_lrs] {|c| c.authorize_filter(:bulk_confirm_draft_on_manifest) }
  before_action :only => [:email_trip_lr, :email_trip_form, :email_submanifest_form, :email_submanifest_lrs] {|c| c.authorize_filter(:email_lr) }
  before_action :only => [:lrs] {|c| c.authorize_filter(:manage_manifests) }
  before_action :only => [:get_manifest_service_option, :lane_service_list, :unload_lrs]  {|c| c.authorize_filter(nil, skip_check=true)}
  before_action :only => [:new_stops_to_trip, :add_stops_to_trip]  {|c| c.authorize_filter(:can_add_new_stop_to_trip)}
  before_action :only => [:get_deps_incidents, :get_temp_deps_summary]  {|c| c.authorize_filter(:manage_deps)}
  before_action :only => [:create_challan_for_transloading_trip, :new_transloading_trip_form, :create_transloading_trip] {|c| c.authorize_filter(:can_create_transloading_trip)}
  before_action :only => [:load_packages] {|c| c.authorize_filter(:can_force_load_consignment_or_packages_to_trip)}
  before_action :only => [:direct_delivery_form, :mark_as_direct_delivery, :cancel_direct_delivery] {|c| c.authorize_filter(:manage_direct_delivery)}
  before_action :only => [:edit_notification_message, :send_push_notification_to_android_app] {|c| c.authorize_filter(:can_send_push_notifications_to_android_app)}
  before_action :get_service_provider
  before_action :set_menu_to_bookings
  # before_action :set_menu_to_challans, :only => [:list_challans, :list_challan_search]
  before_action :get_manifest,        :only => [:show, :lrs, :add_lrs, :add_multiple_lrs_by_numbers, :add_multiple_lrs_by_numbers_form, :from_remove_lrs, :remove_lr,
                                                :unload, :unloadable_consignments_list,
                                                :overridable_consignments_list, :unload_lrs, :map, :route_map,
                                                :route_plan, :sort, :edit, :update, :cancel, :dispatch_form, :confirm_before_dispatch,
                                                :dispatch_update, :manifest_print, :picklist_print, :product_details_print, :trip_print, :form_19_print, :packages,
                                                :force_unload, :change_destination_facility, :change_lr_destination_facility, 
                                                :force_unload_lrs, :loading_sheet_print, :unloading_sheet_print, :get_all_events,
                                                :schedule, :update_manifest, :lrs_label_print, :crossdock_print,:draft_lrs,:confirm_draft_lrs,
                                                :force_lr, :force_add_lr, :old_lr_sort, :lr_sort, :record_lr_scanning, :record_complete_scan_for_manifest_stop, :close_trip_manual, :save_close_trip_manual,
                                                :remove_lrs,:load_packages,:unload_packages,:fetch_ba_list, :record_dock, :record_dock_form, :get_dock_list,
                                                :un_confirm_before_dispatch, :google_trip_distance, :email_trip_form, :email_trip_lr, 
                                                :new_manifest_stop, :create_manifest_stop, :delete_manifest_stop, :rec_delivery,
                                                :edit_trip_type, :edit_eta, :update_eta, :edit_payment_mode, :update_payment_mode, :original_unload_facilities, :weight_volume_details, :manual_lr_number_entry, :generate_last_mile_transport_order,
                                                :new_stops_to_trip, :add_stops_to_trip, :get_deps_incidents, :create_challan_for_transloading_trip, :new_transloading_trip_form, :create_transloading_trip, :show_all_sub_manifests,
                                                :reload_unloaded_lr, :reload_unloaded_lr_into_same_trip, :email_submanifest_form, :email_submanifest_lrs, :eway_bills_details_print, :get_temp_deps_summary, :vehicle_track, :skip_stops, :direct_delivery_form, :mark_as_direct_delivery, :cancel_direct_delivery, :unload_summary_print, :lrs_list_to_add_after_dispatch, :add_lrs_after_dispatch, 
                                                :send_push_notification_to_android_app, :edit_notification_message]
  before_action :only => [:dispatch_form] {|c| c.authorize_filter(nil, skip_check=true)}
  before_action :only => [:reload_unloaded_lr, :reload_unloaded_lr_into_same_trip] {|c| c.authorize_filter(:manage_manifests)}
  before_action :get_sub_manifest, :only => [:email_submanifest_form, :email_submanifest_lrs]
  layout        :get_layout

  def index
    @trip_type = params[:trip_type].presence || (current_user.has_privilege?(:show_trip_type_tabs) ? 'is_pickup_trip' : 'all_trip')
    @manifests = current_user.get_manifest_list_based_on_type(from_ui=true, params[:page], @trip_type)
  end

  def show
    @added_lrs    = @manifest.added_lrs.includes(include_arr).all
    @unloaded_lrs = @manifest.unloaded_lrs.includes(include_arr).all
    @supplementary_service_orders = @manifest.supplementary_service_orders
    @credit_or_debit_notes = @manifest.credit_or_debit_notes
    @direct_pickup_from_customer = @manifest.allow_direct_pickup_from_customer? ? true : false
    get_truck_lists(@manifest.lane_id)
  end

  def new
    @all_lanes = current_user.get_appropriate_lanes(params[:lane]) if params[:lane].present?
    get_truck_lists(params[:lane_id])
    provided_service_option_id = @service_provider.default_manifest_service_option_id(params[:lane_id])
    @manifest = @service_provider.manifests.new(:provided_service_option_id => provided_service_option_id, :lane_id => params[:lane_id])
    @return_url = request.referer
    render_facebox_block
  end

  def load_truck_lists_for_lane
    render :json=> { data: get_truck_lists(params[:lane_id]) }
  end

  def create
    @manifest = @service_provider.manifests.new(params[:manifest])
    number_of_trip_required = params[:number_of_trip].to_i.presence || 1
    begin
      number_of_trip_required.times do |i|
       @trip = @service_provider.manifests.create!(params[:manifest])
      end
      flash[:notice] = "Successfully created trip."
      if number_of_trip_required == 1
        redirect_to manifest_path(@trip&.id)
      else
        redirect_to manifests_path
      end
    rescue Exception => e
      @return_url = params[:return_url]
      get_truck_lists(params[:lane_id])
      flash[:error] = e.message.presence || "Could not create manifest due to error."
      render :action => 'new'
    end
  end

  def draft_lrs
    
  end

  def confirm_draft_lrs_old
    lr_ids = params[:lr_list]
    error = []
    succ = []
    if lr_ids.present?
      lr_ids.each do |lr_id|
        lr = Lr.find_by_id(lr_id)
        if lr.present?
          begin
            attrs_hash = Hash.new
            number = params["#{lr_id}_number".to_sym]
            weight = params["#{lr_id}_weight".to_sym]
            units = params["#{lr_id}_units".to_sym]
            eway_bill_number = params["#{lr_id}_eway_bill_number".to_sym]
            consolidate_eway_bill_number = params["#{lr_id}_consolidate_eway_bill_number".to_sym]
            eway_expiry_date = params["#{lr_id}_eway_expiry_date".to_sym]
            attrs_hash[:number] = number
            attrs_hash[:weight] = weight
            attrs_hash[:provided_service_option_id] = params[:provided_service_option_id]
            attrs_hash[:should_generate_lr_number] = params[:should_generate_lr_number]
            attrs_hash[:truck_category_id] = params[:truck_category_id]
            attrs_hash[:secondary_service_provider_id] = params[:secondary_service_provider_id]
            if lr.weight != weight
              attrs_hash[:weight_updated_manually] = true
            end
            Lr.transaction do
            lr.lr_contents.first.update_attributes(:units => units) if units.present?
            lr.consignment_invoice.first.update_attributes(:eway_bill_number => eway_bill_number ) if eway_bill_number.present?
            lr.consignment_invoice.first.update_attributes(:consolidate_eway_bill_number => consolidate_eway_bill_number ) if consolidate_eway_bill_number.present?
            lr.consignment_invoice.first.update_attributes(:eway_bill_expiry_date => eway_expiry_date ) if eway_expiry_date.present?          
            lr.update_volume
            #lr.lr_contents.first.units = units if units.present?
            lr.confirm_lr_new_transaction(attrs_hash.with_indifferent_access)
            succ << "#{lr.try(:reload).try(:number)}"
          end
          rescue  Exception => e
            error << e.to_s unless error.include?(e.to_s) 
          end
        end
      end
      if error.blank?
        flash[:notice] = "Selected lrs are confirmed"
        redirect_to manifest_path
      else
        flash[:error] = error.join(', ')
        flash[:notice] = "#{succ.join(', ')} lrs are confirmed" if succ.present?
        render :draft_lrs
      end
    else
      flash[:error] = "Please select lrs to confirm"
      redirect_to draft_lrs_manifest_path(@manifest)
    end
  end

  def confirm_draft_lrs
    if params[:provided_service_option_id].blank?
      flash[:error] = "Service option is mandatory for LR confirmation"
      return redirect_to draft_lrs_manifest_path(@manifest)
    end
    lr_ids = params[:lr_list]
    Rails.logger.info("LR NEW NUMBER RANGE issue: 00, manifest_id: #{params[:id]}. Confirm draft_lrs // START // Time.now: #{Time.now}, params: #{params.inspect}")
    if lr_ids.present?
      lr_ids.each_slice(5) do |ids|
        if SidekiqWorker.is_worker_active?(AsyncConfirmDraftLrsWorker)
          Rails.logger.info("manifests-controller---confirm_draft_lrs---AsyncConfirmDraftLrsWorker---")
          AsyncConfirmDraftLrsWorker.set(queue: 'default').perform_async(@manifest.id, ids, params.to_unsafe_h.deep_symbolize_keys)
        else
          Rails.logger.info("manifests-controller---confirm_draft_lrs---DelayedJob---")
          @manifest.send_later(:aysnc_confirm_draft_lrs, ids, params.as_json.with_indifferent_access)
        end
      end

      Rails.logger.info("LR NEW NUMBER RANGE issue: 00, manifest_id: #{params[:id]}. Confirm draft_lrs // END // Time.now: #{Time.now}")
      flash[:notice] = "Selected LRs confirmation in process, kindly refresh after sometime."
      redirect_to manifest_path
    else
      flash[:error] = "Please select LRs to confirm"
      redirect_to draft_lrs_manifest_path(@manifest)
    end
  end

  def fetch_ba_list
    @service_providers = []
    provided_service_option_id = params[:provided_service_option_id].to_i
    provided_service_option = ProvidedServiceOption.find_by_id(provided_service_option_id) 
    @provided_service = provided_service_option.try(:provided_service)
    truck_category_id = params[:truck_category_id]
    req = @manifest.confirm_draft_request_creation(provided_service_option,truck_category_id,current_company)
    if @provided_service.try(:outsourced?) && @manifest.delivery? && @manifest.lane.is_outsourced_delivery_lane
      sp = @manifest.challan.service_provider
      @service_providers = [["#{sp.name}(#{sp.code}) (#{sp.primary_user.try(:contact_details)})", sp.id, {"data-autogen-lr-number" => req.auto_generate_lr_number?(sp)}]]
    elsif @provided_service.try(:outsourced?) && params[:for_confirm] == "true" && @manifest.challan.present?
      sp = @manifest.challan.service_provider
      @service_providers = [["#{sp.name}(#{sp.code}) (#{sp.primary_user.try(:contact_details)})", sp.id, {"data-autogen-lr-number" => req.auto_generate_lr_number?(sp)}]]
    elsif @provided_service.try(:outsourced?)
      @service_providers = current_company.valid_vendor_list_for(req)
    end
    respond_to do |format|
        format.js
    end
  end

  def edit
    render_facebox_block
  end

  def update
    if @manifest.update_attributes(params[:manifest])
      #flash[:notice] = "Manifest updated."
      redirect_back_or_default(manifest_path(@manifest))
    else
      render :action => :edit
    end
  end
  
  def lrs
    ### one we click on + button add consigmnets
    if @manifest.closed?
      flash[:notice] = "This manifest is closed, please create a new one."
      redirect_to manifests_path
    else
      @lrs = @manifest.all_eligible_lrs(include_arr, current_user)
      @added_lrs = @manifest.added_lrs.includes(include_arr).all
    end
  end

  def from_remove_lrs
    if @manifest.closed?
      flash[:notice] = "This manifest is closed, please create a new one."
      redirect_to manifests_path
    else
      @added_lrs  = @manifest.added_lrs.includes(include_arr).all
    end
  end

  def add_multiple_lrs_by_numbers_form
  end

  def add_multiple_lrs_by_numbers
    begin
      if @manifest.closed?
         redirect_to_manifest_show
      elsif !params[:manifest][:lrs_numbers].present?
        flash[:error] = "Please add some LR No's"
        redirect_to add_multiple_lrs_by_numbers_form_manifest_path(@manifest.id)
      elsif params[:manifest][:lrs_numbers].present?
        lr_numbers = params[:manifest][:lrs_numbers].split(/\s*[,;]\s* | \s{2,} | \t | [\r\n]+ /x)

        #lr_added_count = @manifest.find_eligible_lrs_and_add_to_manifest(lr_numbers, current_user.facility_id, current_user)
        case params[:theme]
          when 'LR No.'
            lr_added_count = @manifest.find_eligible_lrs_and_add_to_manifest(lr_numbers, current_user.facility_id, current_user)
            Rails.logger.info "Multileg Check eligible count : #{lr_added_count.inspect}"
            update_lr_for_multileg_movements(params) if lr_added_count > 0
          when 'DO No.'
            lr_added_count = @manifest.find_eligible_lrs_and_add_to_manifest_do_number_wise(lr_numbers, current_user.facility_id, current_user)
          when 'Inv Ref No.'
            lr_added_count = @manifest.find_eligible_lrs_and_add_to_manifest_inventory_ref_wise(lr_numbers, current_user.facility_id, current_user)
          when 'Inv No.'
            lr_added_count = @manifest.find_eligible_lrs_and_add_to_manifest_invoice_number_wise(lr_numbers, current_user.facility_id, current_user)
        end
        lr_failed_count = lr_numbers.count.to_i - lr_added_count.to_i
        flash[:notice] = "Successfully added #{lr_added_count} LRs to trip. Failed to add #{lr_failed_count} LRs."
        redirect_to manifest_path(@manifest.id)
      end
    rescue Exception => e
      flash[:error] = e.message.presence || "Some error in adding Lrs."
      redirect_to manifest_path(@manifest.id)
    end
    end

  def add_lrs
    respond_to do |format|
      if @manifest.closed?
        redirect_to_manifest_show
      elsif params[:lrs].blank?
          flash[:notice] = 'Please select LRs to be added.'
          format.html { render :action => 'lrs' }
          format.js { js_redirect_to(lrs_manifest_path(@manifest)) }
      else
        begin
          update_lr_for_multileg_movements(params)
          @manifest.add_lrs!(get_ids(params[:lrs]), current_user.facility_id)
          @manifest.reload
        format.html { flash[:notice] = "Successfully added LRs."
          redirect_to lrs_manifest_path(@manifest)}
        format.js { js_redirect_to(lrs_manifest_path(@manifest)) }
        rescue Exception => e
          flash[:error] = e.message.presence || "Adding LRs failed as it may have already been added to other Trip or directly procured."
          format.html { render :action => 'lrs' }
          format.js { js_redirect_to(lrs_manifest_path(@manifest)) }
        end
      end
    end
  end

  def edit_notification_message
    if @manifest.closed? || @manifest.status == Manifest::COMPLETED
      flash[:notice] = "Manifest is closed/complete, cannot send notifications."
      redirect_to manifest_path(@manifest)
    else
      render_facebox_block
    end
  end

  def send_push_notification_to_android_app 
      if @manifest.closed? || @manifest.status == Manifest::COMPLETED
        flash[:notice] = "Manifest is closed/complete, cannot send notifications."
        redirect_to manifest_path(@manifest)
      elsif @manifest.delivery_user.present? && @manifest.device_tokens.present?
        if params[:message].present? && params[:app_name].present?
          resp = @manifest.send_push_notification_to_android_app(params[:message], params[:priority].presence || 'normal', params[:app_name])
          if resp.present?
            flash[:notice] = "Successfully sent notification."
          else
            flash[:error] = "Could not send notification"
          end
          redirect_to manifest_path(@manifest.id)
        else 
          flash[:error] = "Please enter notification message to be sent and the android app to send it to"
          redirect_to edit_notification_message_manifest_path(@manifest)
        end
     
      else
        flash[:error] = "Notification not sent, delivery user not assigned or device token missing"
        redirect_to manifest_path(@manifest.id)
      end

  end

  def lrs_list_to_add_after_dispatch
    @lrs = @manifest.all_eligible_lrs(include_arr, current_user, true)
  end

  def add_lrs_after_dispatch
    respond_to do |format|
      if @manifest.closed?
        redirect_to_manifest_show
      elsif params[:lrs].blank?
        flash[:notice] = 'Please select LRs to be added.'
        format.html { render :action => 'lrs' }
        format.js { js_redirect_to(lrs_manifest_path(@manifest)) }
      else
        begin
          @manifest.add_lrs!(get_ids(params[:lrs]), current_user.facility_id)
          @manifest.reload
        format.html { flash[:notice] = "Successfully added LRs."
          redirect_to lrs_list_to_add_after_dispatch_manifest_path(@manifest)}
        format.js { js_redirect_to(lrs_list_to_add_after_dispatch_manifest_path(@manifest)) }
        rescue Exception => e
          flash[:error] = e.message.presence || "Adding LRs failed as it may have already been added to other Trip or directly procured."
          format.html { render :action => 'lrs' }
          format.js { js_redirect_to(lrs_manifest_path(@manifest)) }
        end
      end
    end
  end

  def remove_lrs
    respond_to do |format|
      if @manifest.closed? #TODO: we need to check if it has been dispatched from this facility
        redirect_to_manifest_show
      elsif params[:lrs].present? && @manifest.remove_lrs(get_ids(params[:lrs]))
        multipeg_update_consignee_remove_lr(params)
        redirect_path = params[:remove_lrs] == "true" ? from_remove_lrs_manifest_path(@manifest, remove_lrs: true) : lrs_manifest_path(@manifest)
        format.html {
          flash[:notice] = "Successfully removed LRs."
          redirect_to redirect_path
        }
        format.js { js_redirect_to(redirect_path) }
      else
        if params[:lrs].blank?
          flash[:notice] = 'Please select LRs to be removed.'
        else
          flash[:notice] = "Removing LRs failed as it may have already been removed."
        end
        format.html { render :action => 'lrs' }
        format.js { js_redirect_to(lrs_manifest_path(@manifest)) }
      end
    end
  end

  def manual_lr_number_entry
  end

  def generate_last_mile_transport_order
      attrs = params[:manifest][:secondary_lr_details]

      @success_secondary_lr_creation_count = 0
      @fail_secondary_lr_creation_count = 0
      error_msg = []
      _lrs  = @manifest.added_lrs.includes(include_arr).all

      attrs.each do |key, value|
        @lr = _lrs.detect{|_lr| _lr.id == key.to_i}
        lm_lr_number = value["secondary_lr_number"]

        facility_id = @manifest.origin_facility_id
        user_id = current_user.id
        dispatch_time = Time.current

        next if (@lr.is_closed && !@lr.delivered?) || @lr.is_full_load? || @lr.secondary_transport_order.present?
         if @lr.generate_last_mile_lrs_with_error_handling!(user_id, facility_id, @manifest.secondary_service_provider, dispatch_time, lm_lr_number, false, false)
            @success_secondary_lr_creation_count += 1
         else
            msg = @lr.errors.full_messages.present? ? @lr.errors.full_messages : ["Unable to create Secondary Lr."]
            error_msg += ["Lr#: #{@lr.number} : #{msg.join(",")}"]
         end
       end

     if @fail_secondary_lr_creation_count > 0
      flash[:notice] = "Secondary Lr Created for  #{@success_secondary_lr_creation_count} consignments."
      flash[:error] = error_msg.safe_join_for_html("<br/>")
      redirect_to manual_lr_number_entry_manifest_path(@manifest.id)
      else
      flash[:notice] = "Secondary Lr Created for #{@success_secondary_lr_creation_count} consignments."
      flash[:error] = error_msg.safe_join_for_html("<br/>")
      redirect_to manifest_path(@manifest.id)
    end
  end

  def get_manifest_service_option
    provided_service_option_id = @service_provider.default_manifest_service_option_id(params[:lane_id])
    if params[:from_summary_edit] == "true"
      pso_list = @service_provider.try(:provided_service_option_list_with_attrs)
    else
      pso = ProvidedServiceOption.find_by_id provided_service_option_id
    end
    lane = Lane.find_by_id(params[:lane_id])
    shipper_list = []
    if lane && lane.vehicle_request_only
      if lane.shipper.present?
        shipper_list << lane.shipper.name << lane.shipper.id
      else
        shipper_list = current_company.primary_customer_name_list.unshift(['Select Shipper',""])
      end
    end

    if (pso.present? || pso_list.present?) || !shipper_list.blank?
      pso_list ||= [pso.name, pso.id, pso.service_option.service.is_partial_load]
      render json:  {pso_list: pso_list, shipper_list: shipper_list}
    else
      render json:  false
    end
  end

  def rec_delivery
    @facility_list = current_user.facility_list
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

## Addition of the remove_lrs functionality resulted in commenting out remove_lr functionality

  # def remove_lr
  #   lr = @service_provider.lrs.find(params[:lr_id])
  #   respond_to do |format|
  #     if @manifest.closed? #TODO: we need to check if it has been dispatched from this facility
  #       redirect_to_manifest_show
  #     elsif lr && @manifest.remove_lr(lr.id)
  #       @lrs        = @manifest.all_eligible_lrs(include_arr, current_user)
  #       @added_lrs  = @manifest.added_lrs.includes(include_arr).all
  #       format.html { flash[:notice] = "Removed LR."
  #         redirect_to lrs_manifest_path(@manifest)}
  #       format.js
  #     else
  #       @lrs        = @manifest.all_eligible_lrs(include_arr, current_user)
  #       @added_lrs  = @manifest.added_lrs.includes(include_arr).all
  #       flash[:notice] = 'Could not remove LR.'
  #       format.html { render :action => 'lrs' }
  #       format.js { js_redirect_to(lrs_manifest_path(@manifest)) }
  #     end
  #   end
  # end

  def unload
    if @manifest.pickup?
      @unload_action = @manifest.unloadable_action_based_manifest_lrs_at(current_user.facility_ids, "Pickup & Unload").count > 0 ? "Pickup & Unload" : "Unload" if @manifest.is_out_for_pickup?
      mlrs = @manifest.unloadable_manifest_lrs_at(current_user.facility_ids)
      if mlrs.present? && @manifest.has_partially_loaded_lrs(mlrs)
        flash[:error] = "All consignments not loaded." 
        redirect_to request.referer
      end
    end
  end

  def unloadable_consignments_list
    @unloadable_mlrs = @manifest.unloadable_action_based_manifest_lrs_at(current_user.facility_ids, params[:unload_action])
    respond_to do |format|
      format.js {render layout: false}
    end
  end

  def weight_volume_details
     @lrs = @manifest.lrs
     @lrs_weight = @lrs.map { |lr| lr.weight_in_kgs.to_f}.sum
     @lrs_volume = @lrs.map { |lr| lr.volume_in_cft.to_f}.sum
     weight_volume_hash = @lrs.map do |lr|
       lr.weight_and_volume_by_product_category
     end
      @total_weight_and_volume = weight_volume_hash.each_with_object({}) do |h, new_hash|
      new_hash.merge!(h) { |_, v1, v2|  v1.zip(v2).map(&:sum) }
    end
     @total_weight_and_volume
     render_facebox_block
  end

  def overridable_consignments_list
    @overridable_mlrs = @manifest.overridable_manifest_lrs_for_facility(params["facility"])
    respond_to do |format|
      format.js {render layout: false}
    end
  end

  def original_unload_facilities
    ps = @manifest.visible_planned_stops.where(facility_id: params["facility_id"]).first
    faciliites = @manifest.visible_planned_stops.where("sequence > ?",ps.sequence).map { |ps| [ps.facility.name, ps.facility_id] }
    render :json=> { data: faciliites  }
  end

  def manifest_numbers_filter
    @filter_result = true
    @display_query = params[:numbers]
    @referer = params[:referer]
    # q  = params[:numbers].try(:dup)
    q = params[:numbers].split(',').map(&:strip).join(',')
    if q.present?
      numbers = q.split(',')
      filter_results = Manifest.where(:number => numbers, :status => Manifest::ACTIVE).limit(DEFAULT_BULK_UNLOAD_SIZE)
      @manifests = filter_manifests(filter_results).paginate :per_page => DEFAULT_BULK_UNLOAD_SIZE
    else
      @manifests = []
    end
    @manifests
    render :action => 'index'
  end

  def unload_lrs
    unloaded_at_facility = Facility.find_by_id(params[:manifest][:unloaded_at_facility_id]) if params[:manifest][:unloaded_at_facility_id].present?
    unload_time = params[:manifest][:unload_time].presence
    unload_time = unload_time.present? && Time.zone.parse(unload_time) || Time.current
    unload_delay_reason_id = params[:manifest][:unload_delay_reason_id]
    pickup_attempt = params[:consignments].presence && params[:consignments][:notok].presence && params[:consignments][:notok].values.map{|e_h| e_h[:attempt_at]}.compact.presence || []
    is_seal_intact = 'true' == params[:manifest][:is_seal_intact]
    is_seal_mismatch = 'true' == params[:manifest][:is_seal_mismatch]
    actual_seal_number = params[:manifest][:actual_seal_number]
    dispatch_date = @manifest.last_dispatch_time.presence || unload_time
    is_valid_attempt = !@manifest.is_out_for_pickup? || pickup_attempt.blank? ? true : ((dispatch_date < Time.zone.parse(pickup_attempt.min)) && (Time.zone.parse(pickup_attempt.max) <= (unload_time + 60))) #senthil :- just added 1 minutes 
    is_valid_delay = !@manifest.is_unload_delay_reason_required?(unloaded_at_facility, unload_time, params[:manifest][:unload_delay_reason_id])
    delivery_desc = params[:consignments].present? || @manifest.added_lrs.present?
    is_check_out_pending = @manifest.check_gate_check_out_is_pending(params[:manifest][:unloaded_at_facility_id])
    unload_notes = params[:manifest][:unload_notes].presence
    close_notes = params[:manifest][:close_notes].presence
    if unloaded_at_facility.present? && !is_check_out_pending && dispatch_date <= unload_time && is_valid_attempt && is_valid_delay
      begin
        Manifest.transaction do 
          @manifest.raise_seal_number_unload_events(is_seal_intact, is_seal_mismatch, actual_seal_number, unloaded_at_facility.name, unload_time,delivery_desc, false, unload_notes)
          @manifest.manifest_lrs.map(&:lr).map{|lr| @manifest.remove_lr(lr.id) if lr.unconfirmed? } if @manifest.lane_consider_draft_lr? && (params[:unload].blank? || params[:unload][:action] != "Pickup Attempt")
          @manifest.remove_attempted_lrs if @manifest.is_out_for_pickup?
          @manifest.reload
          if (params[:consignments].present? && (params[:consignments][:ok].present? || params[:consignments][:notok].present? || params[:consignments][:un_delivered].present?)) ||
              @manifest.unload_empty_manifest_allowed_at(unloaded_at_facility.id)
            lr_list = if params[:consignments].present?
                        Lr.find((params[:consignments][:ok].present? ? params[:consignments][:ok] : []) +
                                (params[:consignments][:notok].present? ? params[:consignments][:notok].keys : []) +
                                (params[:consignments][:un_delivered].present? ? params[:consignments][:un_delivered].keys : []))
                      else
                        []
                      end
  
            params[:consignments] = {} if params[:consignments].blank?
            params[:unload] = {} if params[:unload].blank?
              flag = @manifest.action_based_unload_lrs(lr_list,
                                                       unloaded_at_facility,
                                                       current_user,
                                                       false,
                                                       params[:consignments][:notok].presence || {},
                                                       unload_time,
                                                       params[:consignments][:un_delivered].presence || {},
                                                       params[:unload][:action].presence || "Unload",
                                                       unload_delay_reason_id,
                                                       params[:consignments][:loading_finished_at].presence || {},
                                                       unload_notes,
                                                       close_notes,params[:bulk_unload])
              if flag
                if params[:consignments].present?
                  flash[:notice] = "Successfully unloaded LRs."
                else
                  flash[:notice] = "Successfully closed Trip."
                end
              end
          end
        end
      rescue Exception => e
        flash[:error] = e.to_s
      end
      redirect_to @manifest unless params[:bulk_unload].present?
    else
      if params[:manifest][:unloaded_at_facility_id].blank?
        flash[:notice] = 'Please select unload facility.'
      elsif is_check_out_pending
        flash[:error] = "Gate Check Out pending in #{@manifest.vehicle_available_at_facility_name}"
      elsif dispatch_date > unload_time
        flash[:error] = "Unloaded at cannot be less than #{dispatch_date}."
      elsif !is_valid_attempt
        flash[:error] = "Pickup Attempt should be greater than #{TranstechHelper.notify_date(dispatch_date)} and less than or equal to #{TranstechHelper.notify_date(unload_time)}."
      elsif !is_valid_delay
        flash[:error] = "Delay reason is mandatory for delayed unload"
      end
      @unloadable_mlrs = @manifest.unloadable_manifest_lrs_at(current_user.facility_ids)
      render :action => 'unload'
    end
  end

  def force_unload
  end

  def change_destination_facility
  end

  def change_lr_destination_facility
    lr_ids = params[:consignments].present? ? params[:consignments][:ok] : []
    begin
    if lr_ids.present? && @manifest.change_mlr_exit_facility(lr_ids.compact, params["exit_facility"].to_i)
      flash[:notice] = "Successfully Overrided Destination Facility of LRs."
      redirect_to @manifest
    else
      flash[:error] = "Unable to Override Destination Facility"
      render action: 'change_destination_facility'
    end
    rescue Exception => e
      flash[:error] = e.to_s
      render action: 'change_destination_facility'
    end
  end

  def force_unload_lrs
    unload_facility_id = params[:manifest][:unloaded_at_facility_id]
    unloaded_at_facility = Facility.find_by_id(unload_facility_id) if unload_facility_id.present?
    unload_time = params[:manifest][:unload_time].presence
    unload_time = unload_time.present? && Time.zone.parse(unload_time) || Time.current
    dispatch_date = @manifest.last_dispatch_time.presence || unload_time
    unload_delay_reason_id = params[:manifest][:unload_delay_reason_id].presence
    unload_notes = params[:manifest][:unload_notes].presence
    close_notes = params[:manifest][:close_notes].presence

    if  dispatch_date <= unload_time
    if unloaded_at_facility.present?
      is_seal_intact = 'true' == params[:manifest][:is_seal_intact]
      is_seal_mismatch = 'true' == params[:manifest][:is_seal_mismatch]
      actual_seal_number = params[:manifest][:actual_seal_number]
      begin
        Manifest.transaction do
          @manifest.raise_seal_number_unload_events(is_seal_intact, is_seal_mismatch, actual_seal_number, unloaded_at_facility.name, unload_time, nil, true, unload_notes)
          @manifest.force_unload!(unloaded_at_facility, user=nil, unload_time, unload_delay_reason_id, unload_notes, close_notes)
          flash[:notice] = "Successfully unloaded LRs."
          redirect_to @manifest
        end
      rescue Exception => e
        flash[:error] = e.message.presence || "Unable to force unload the trip"
        render action: 'force_unload'
      end
    else
      flash[:notice] = 'Please select unload facility.'
      render action: 'force_unload'
    end
    else
      flash[:error] = "unload date cannot be less than #{dispatch_date} ."
      render action: 'force_unload'
    end
  end

  def map
    @lrs        = @manifest.all_eligible_lrs(include_arr, current_user)
    @added_lrs  = @manifest.added_lrs.includes(include_arr)
    # Lr.group_by_destination_city(@added_lrs, @lrs)
    initialize_map([@manifest.final_destination_facility], 7, focus=true)
    show_lrs(@added_lrs, type='added')
    show_lrs(@lrs, type='normal')
    respond_to do |format|
      format.html
      format.js {render_to_facebox}
    end
  end

  def route_map
    origin_facility = @manifest.try(:challan).try(:consignor_address).presence || @manifest.origin_facility
    @origin = {title: origin_facility.try(:full_name), position: origin_facility.try(:latlng), icon: "http://maps.google.com/mapfiles/ms/icons/purple-dot.png"}

    lat, lng, location, @last_tracked_time = @manifest.last_tracked_latlng_location
    @current_location = {title: location, position: [lat.to_f, lng.to_f], icon: "http://maps.google.com/mapfiles/ms/icons/truck.png"}
    trip_dest = @manifest.try(:challan).try(:consignee_address).presence || @manifest.try(:final_destination_facility)
    trip_dest_hash = [{title: trip_dest.try(:full_name), position: trip_dest.try(:coordinate).try(:latlng), icon: "http://maps.google.com/mapfiles/ms/icons/red-dot.png"}]
    if @manifest.manifest_stops.present?
      stop_coordinates = @manifest.manifest_stops.reject(&:is_skipped?).select{|ms| ms.try(:latlng).compact.present? || ms.try(:facility).present?}.map{ |c| {title: (c.try(:facility).try(:full_name).presence || c.try(:area_and_city)) + " (#{c.try(:stop_type).try(:humanize)})",
                                                            position: c.try(:latlng).compact.present? ? c.try(:latlng) : c.try(:facility).try(:latlng),
                                                            icon: "http://maps.google.com/mapfiles/ms/icons/red-dot.png",
                                                            visited: c.vehicle_left_actual_time.present? }}
      @stops = ([@current_location[:title].present? ?  @current_location : @origin] + stop_coordinates + trip_dest_hash).uniq{|l| l[:title]}
    else
      stop_coordinates = @manifest.delivery? ? @manifest.added_lrs.map(&:destination_coordinate) : 
                      @manifest.line_haul? ? @manifest.visible_planned_stops.map(&:facility).map(&:coordinate).compact.flatten : 
                      @manifest.is_out_for_pickup? ? @manifest.added_lrs.map(&:origin_coordinate) : []
      @stops = stop_coordinates.map{ |c| {title: c.try(:facility).try(:full_name).presence || c.try(:area_and_city), 
                                          position: c.try(:latlng),
                                          icon: "http://maps.google.com/mapfiles/ms/icons/red-dot.png"}}
      @stops = ([@current_location[:title].present? ?  @current_location : @origin] + @stops + trip_dest_hash).uniq{|l| l[:title]}
    end
  end

  def new_manifest_stop
    render_facebox_block
  end

  def create_manifest_stop
    stop_attrs = params[:manifest][:manifest_stops_attributes]
    begin
      if @manifest.create_manifest_stops_with_attrs(stop_attrs)
        flash[:notice] = "Trip Stop Created Successfully"
      else
        flash[:error]  = "Trip Stop Creation failed"
      end
      redirect_to route_plan_manifest_path(@manifest)
    rescue Exception => e
      @manifest.errors.add(:base, e.message)
      render :action => 'new_manifest_stop', :id => @manifest.id
    end
  end

  def delete_manifest_stop
    if @manifest.delete_manifest_stop(params[:stop_id])
      @manifest.recheck_stop_distance(true) if params[:regenerate_stops].to_s == "true" && @manifest.can_record_geoarc_distance?
      flash[:notice] = "Trip Stop Deleted Successfully"
    else
      flash[:error]  = "Delete Operation failed"
    end
    redirect_to route_plan_manifest_path(@manifest)
  end

  def new_stops_to_trip
     render_facebox_block
  end

  def add_stops_to_trip
     if @manifest.create_stops_for_trip(params[:manifest],current_user)
       flash[:notice] = "Stop Added Successfully."
     else
       flash[:error] = "Unable to add stop."
     end
     redirect_to  manifest_path(@manifest)
  end

  def route_plan
    @manifest.generate_all_appropriate_stops(params[:regenerate_stops].to_s == "true")
    manually_resequenced = @manifest.can_record_geoarc_distance? && 
            (params[:regenerate_stops].to_s == "true" || params[:type] == "sequencing" || @manifest.manifest_stops.sum{|ms| ms.distance.presence || 0}.to_i == 0 || (!@manifest.dispatched? && @manifest.manifest_stops.select(&:is_skipped?).present?))
    @manifest.recheck_stop_distance if manually_resequenced
    @manifest.trigger_rating_for_manifest if params[:type] == "sequencing"
    @manifest_stops = @manifest.manifest_stops.sort_by(&:stop_sequence)
    respond_to do |format|
      format.html
      format.js
    end
  end

  def skip_stops
    begin
    if @manifest.skip_selected_stops(params, current_user)
      flash[:notice] = "Stops skipped Successfully."
    else
       flash[:error] = "Unable to skip stops."
    end
    rescue Exception => e
      flash[:error] = e.message
    end
    redirect_to route_plan_manifest_path
  end

  def schedule
    render_facebox_block
  end

  def sort
    manifest_stops = @manifest.manifest_stops
    manifest_stops.each do |manifest_stop|
      if stop_sequence = params[:manifest_stops_table].index(manifest_stop.id.to_s)
        unless manifest_stop.stop_sequence == stop_sequence + 1
          manifest_stop.update_attribute(:stop_sequence, stop_sequence + 1) 
          @manifest.update_attributes(manually_resequenced: true)
        end
      end
    end
    manually_resequenced = @manifest.manually_resequenced? || manifest_stops.sum{|ms| ms.distance.presence || 0}.to_i == 0
    @manifest.recheck_stop_distance(true) if manually_resequenced && @manifest.can_record_geoarc_distance?
    render :nothing => true, :status => 200
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    q  = params[:q].try(:dup)
    if q.present?
      query = "(service_provider:#{current_company.id}) #{q}"
      search = ActsAsXapian::Search.new([Manifest], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      manifests = search.results.collect { |result| result[:model] } rescue []
      @manifests = filter_manifests(manifests).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE rescue []
    else
      @manifests = []
    end
    @manifests
    render :action => 'index'
  end

  def challans
    start_date = 1.days.ago
    end_date   = Date.current + 1.days
    if params[:challan_ids].present?
      @challans = current_company.challans_or_outgoing_lrs.where(id: params[:challan_ids]).order('created_at DESC').paginate(:page => params[:page])
    else
       #@challans = current_company.challans_or_outgoing_lrs.where(:state => Lr::DASHBOARD_STATUS_ARRAY).order('id DESC').limit(180).all.paginate(:page => params[:page]) #perf gain. show only 6 pages
       #@challans = current_company.challans_or_outgoing_lrs.where(:state => Lr::DASHBOARD_STATUS_ARRAY).where('delivered_at is ? OR (delivered_at BETWEEN ? AND ?)', nil, start_date, end_date).where('type = ? OR shipper_id != service_provider_id', 'Challan').order('id DESC').paginate(:page => params[:page])
       @challans = current_user.try(:dashboard_challans, params[:page])
    end
  end
  
  def vehicle_orders
    @vos = current_user.service_provider_vos(limit=180).all
  end

  def challan_search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    query    = params[:q].try(:dup)
    if query.present?
      query = "(customer:(#{current_user.employed_by.id}) AND #{query}"
      search = ActsAsXapian::Search.new([Challan, Lr], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      challans = search.results.collect { |result| result[:model] } rescue []
      @challans = filter_challans(challans).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE rescue []
    else
      @challans = []
    end
    @challans
    render :action => 'challans'
  end

  def vehicle_order_search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    query    = params[:q].try(:dup)
    if query.present?
      search = ActsAsXapian::Search.new([VehicleOrder, Challan], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      vos  = search.results.collect { |result| result[:model] }
      @vos = filter_vos(vos).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    else
      @vos= []
    end
    @vos
    render :action => 'vehicle_orders'
  end

  def list_challans
    @challans = current_user.loadable_challans(return_challan_status,params[:page])
  end

  def list_challan_search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    query    = params[:q].try(:dup)
    if query.present?
      query = "((service_provider:(#{current_user.employed_by.id})) AND (#{return_challan_status.is_a?(Array) ? return_challan_status.join(' OR ') : return_challan_status})) " + query
      search = ActsAsXapian::Search.new([Challan], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      @challans = search.results.collect { |result| result[:model] }.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    else
      @challans = []
    end
    @challans
    render :action => 'list_challans'
  end

  def cancel
    respond_to do |format|
      if @manifest.cancel!
        format.html { flash[:notice] = "Successfully cancelled the manifest."; redirect_to_referer_or_default(manifests_path) }
        format.js
      else
        flash[:error] = "Failed to cancel the manifest."
        format.html { redirect_to_referer_or_default(manifests_path) }
        format.js { js_redirect_to(request.referer || manifests_path) }
      end
    end
  end

  def confirm_before_dispatch
    if @manifest.confirm_before_dispatch(current_user)
      flash[:notice] = "Successfully Confirmed to Dispatch"
      redirect_back_or_default(manifest_path(@manifest))
    else
      flash[:error] = "Unable to confirm to dispatch"
      redirect_back_or_default(manifest_path(@manifest))
    end
  end

  def un_confirm_before_dispatch
    begin
      if @manifest.dispatch_event.blank? && @manifest.un_confirm_before_dispatch(current_user)
        flash[:notice] = "Successfully Un-Confirmed to Dispatch"
      else
        flash[:error] = "Unable to un-confirm to dispatch"
      end
    rescue Exception => e
      flash[:error] = e.message
    end
    redirect_back_or_default(manifest_path(@manifest))
  end

  def dispatch_form
    @event = build_new_event(@manifest)
    @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@manifest.class.name, Event::DISPATCHED).try(:id)
    render_facebox_block 
  end

  def dispatch_update
    # raise dispatch event, update VHC with seal#
    begin
      challan = @manifest.challan
      if challan&.type == "Lr" && challan.volumetric_weight_input.to_f.round(3) < TranstechHelper.convert_weight(challan.weight_measure, challan.weight, challan.volumetric_weight_input_measure).to_f.round(3)
        flash[:error] = 'Billable weight must be greater than weight'
        redirect_back_or_default(params[:return_url])
      elsif @manifest.can_be_dispatched?(current_user.facility_ids) || @manifest.can_trasloading_trip_dispacted_from_city(current_user)
          @manifest.dispatch(params[:event])
        flash[:notice] = "Successfully recorded dispatch"
        redirect_to(redirect_path_after_dispatch_challan(@manifest))
      else
        error_message = @manifest.closed? ? "Trip already closed" : "Trip already Dispatched"
        flash[:error] = error_message
        redirect_back_or_default(params[:return_url])
      end
    rescue Exception => e
      @event = @manifest.events.new(params[:event])
      @event.errors.add(:base, e.message)
      render :action => 'dispatch_form', :id => @manifest.id
    end
  end

  def get_all_events
    @events = @manifest.all_events(current_user)
    respond_to do |format|
      format.js
    end
  end

  def redirect_path_after_dispatch_challan(manifest)
    return params[:return_url] if params[:return_url].present?
    manifest_path(manifest)
  end

  def product_details_print
    print_template_name = @manifest.product_details_print_template(current_company)
    render_print(print_template_name, @manifest.product_details_print_xml(current_user), [@manifest.service_provider_id].compact)
  end

  def picklist_print
    @manifest.generate_barcode
    print_template_name = @manifest.picklist_print_template(current_company)
    render_print(print_template_name, @manifest.picklist_print_xml(current_user), [@manifest.service_provider_id].compact)
  end

  def trip_print
    @manifest.generate_barcode
    print_template_name = @manifest.trip_print_template(current_company)
    render_print(print_template_name, @manifest.trip_print_xml, [@manifest.service_provider_id].compact)
  end

  def form_19_print
    print_template_name = @manifest.form_19_print_template(current_company)
    render_print(print_template_name, @manifest.form_19_print_xml, [@manifest.service_provider_id].compact)
  end

  # for printing sub manifests
  def manifest_print
    @manifest.generate_barcode
    print_template_name = @manifest.manifest_print_template(current_company)
    render_print(print_template_name, @manifest.manifest_print_xml(current_user, :dispatch , :all), [@manifest.service_provider_id].compact)
  end

  def eway_bills_details_print
    @manifest.generate_barcode
    print_template_name = @manifest.eway_bills_details_print_template(current_company)
    render_print(print_template_name, @manifest.eway_bills_details_print_xml(current_user, :dispatch , :all), [@manifest.service_provider_id].compact)
  end

  def loading_sheet_print
    print_template_name = @manifest.loading_sheet_print_template(current_company)
    render_print(print_template_name, @manifest.manifest_print_xml(current_user, :load), [@manifest.service_provider_id].compact)
  end

  def unloading_sheet_print
    print_template_name = @manifest.unloading_sheet_print_template(current_company)
    render_print(print_template_name, @manifest.manifest_print_xml(current_user, :unload), [@manifest.service_provider_id].compact)
  end

  def unload_summary_print
    print_template_name = @manifest.unload_summary_print_template(current_company)
    render_print(print_template_name, @manifest.manifest_print_xml(current_user, :unload, :unloaded), [@manifest.service_provider_id].compact)
  end

  def lrs_label_print
    print_template_name = @manifest.lrs_label_print_template(current_company)
    orig_shipper_ids = @manifest.lrs.map(&:original_shipper_id).uniq
    orig_shipper_id = orig_shipper_ids.first if orig_shipper_ids.size == 1
    render_print(print_template_name, @manifest.lrs_label_xml(current_user), [orig_shipper_id, @manifest.shipper_id, @manifest.service_provider_id].compact.uniq)
  end

  def crossdock_print
    print_template_name = @manifest.crossdock_print_template(current_company)
    render_print(print_template_name, @manifest.manifest_print_xml(current_user), [@manifest.service_provider_id].compact)
  end

  def packages
    @lr = Lr.find_by_id(params[:lr])
    @manifest_lr = @manifest.manifest_lrs.find_by_lr_id(@lr.id) if @lr.present?
    if @manifest_lr.blank?
      flash[:notice] = "Consignment not found in Trip"
      redirect_to manifest_path(@manifest)
    end
  end

  def load_packages
    @lr = Lr.find_by_id(params[:lr])
    @manifest_lr = @manifest.manifest_lrs.find_by_lr_id(@lr.id) if @lr.present?
    @lr.master_lr.generate_package_items if @lr.present? && @lr.display_package_items.blank?
    if @manifest_lr.blank?
      flash[:error] = "Consignment not found in Trip"
      redirect_to manifest_path(@manifest)
    elsif @lr.reload && @lr.master_lr.display_package_items.size != @lr.number_of_package_labels
      flash[:error] = "All the Package Labels not created"
      respond_to do |format|
        format.html { redirect_to manifest_path(@manifest)}
        format.js { js_redirect_to(manifest_path(@manifest)) }
      end
    elsif params[:type].present? && params[:type]=='load'
      facility = @manifest.get_appropriate_service_provider_facility(current_user)
      @manifest.load_all_packages(@lr,current_user)
      flash[:notice] = "Packages loaded Successfully"
      redirect_to manifest_path(@manifest)
    elsif params[:type].present? && params[:type]=='undo_load'
      if @manifest_lr.undo_load!(current_user)
        flash[:notice] = "Undo loaded packages Successfully done"
      else
        flash[:error] = @manifest_lr.errors.full_messages.join(',').presence || "Cannot undo loaded Consignment"
      end
      redirect_to manifest_path(@manifest)
    else
      render_facebox_block
    end
  end

  def unload_packages
    @lr = Lr.find_by_id(params[:lr])
    @manifest_lr = @manifest.manifest_lrs.find_by_lr_id(@lr.id) if @lr.present?
    @lr.master_lr.generate_package_items if @lr.present? && @lr.display_package_items.blank?
    if @manifest_lr.blank?
      flash[:error] = "Consignment not found in Trip"
      redirect_to manifest_path(@manifest)
    elsif @lr.reload && @lr.master_lr.package_items.size != @lr.number_of_package_labels
      flash[:error] = "All the Package Labels not created"
      respond_to do |format|
        format.html { redirect_to manifest_path(@manifest)}
        format.js { js_redirect_to(manifest_path(@manifest)) }
      end
    elsif params[:type].present? && params[:type]=='unload'
      @manifest.unload_all_packages(@lr,current_user)
      flash[:notice] = "Packages unloaded Successfully"
      redirect_to manifest_path(@manifest)
    else
      render_facebox_block
    end
  end

  def update_manifest
    if @manifest.update_attributes(params[:manifest])
      flash[:notice] = "Successfully updated."
      render json: { success: "Successfully updated" }.as_json
    else
      flash[:error] = @manifest.errors.first.try(:last) || "Unable to update."
      render json: { error: "Unable to updated" }.as_json
    end
  end

  def fetch_summary_data
    @manifest = @service_provider.manifests.where(id: params[:id]).preload(:manifest_packages, {lrs: [:lr_contents, :service_provider, :shipper]}).last
    if @manifest.present?
      if @manifest.closed?
        data = {size: @manifest.unloaded_lrs.size, items: @manifest.added_lrs_total_items, weight: @manifest.total_weight_in_kgs.round(3), weight_pct: @manifest.lrs_weight_percentage, volume: @manifest.total_volume_in_cft.round(3), volume_pct: @manifest.lrs_volume_percentage, chargable_weight: @manifest.total_chargable_weight_in_kgs, chargable_weight_pct: @manifest.chargable_weight_utilized_percentage}
      else
        data = {size: @manifest.added_lrs.size, items: @manifest.added_lrs_total_items, weight: @manifest.added_lrs_total_weight_in_kgs.round(3), weight_pct: @manifest.weight_percentage, volume: @manifest.added_lrs_total_volume_in_cft.round(3), volume_pct: @manifest.volume_percentage, chargable_weight: @manifest.added_lrs_total_chargable_weight_in_Kgs, chargable_weight_pct: @manifest.added_lrs_chargable_weight_utilized_percentage}
      end
      if params["without_package_count"].blank? || params["without_package_count"] == "false"
        data["package_count"] = "#{@manifest.loaded_packages_count}/#{@manifest.lr_packages_count}"
        data["unloaded_count"] = "#{@manifest.unloaded_packages_count}/#{@manifest.lr_packages_count}"
        data["lrs_loaded_count"] = "#{@manifest.vehicle_loaded_lrs_count}/#{@manifest.manifest_lrs.count}"
        data["lrs_unloaded_count"] = "#{@manifest.vehicle_unloaded_lrs_count}/#{@manifest.manifest_lrs.count}"
      end
      flash[:notice] = "Successfully updated."
      render json: { success: "Successfully updated", data: data }.as_json
    else
      flash[:error] = "Unable to fetch."
      render json: { error: "Unable to fetch" }.as_json
    end
  end

  def force_lr
    @direct_pickup_from_customer = @manifest.allow_direct_pickup_from_customer? ? true : false
    return nil unless params[:lr_number]
    if params[:lr_number].present?
      @lr = @manifest.find_force_eligible_lr_with_error_handling(params[:lr_number], current_user)
      if @lr.present?
        flash[:notice] = nil
      else
        flash[:notice] = @manifest.errors.present? ? @manifest.errors.full_messages.join(",") : "Enter valid LR Number"
      end
    else
      flash[:notice] = "Enter LR Number"
    end
  end

  def force_add_lr
    @lr = current_company.lrs.find_by_id(params[:lr_id]) if params[:lr_id].present?
    unload_facility_id = params[:manifest].present? && params[:manifest][:unloaded_at_facility_id] || nil
    begin
      if unload_facility_id.blank? && @manifest.force_add_lr_unload_facility(@lr).present?
        flash[:error] = "Please select Unload Facility"
        render :action => 'force_lr'
      elsif !@manifest.can_force_add_lr?
        flash[:error] = "Cannot force add LRs to this trip"
        render :action => 'force_lr'
      elsif params[:dispatch_flag].present? && (params[:dispatch_date].blank? || (params[:dispatch_date].to_date < @manifest.first_dispatch_date.try(:to_date)))
        flash[:error] = "Invalid dispatch date : Blank date or date earlier than trip's dispatch date"
        render :action => 'force_lr'
      elsif !@manifest.is_out_for_pickup? && @manifest.send(:dispatch_pending_facilities).blank? && !@manifest.can_dispatch_from_city? && params[:dispatch_flag].blank?
        flash[:error] = "Please enter dispatch information"
        render :action => 'force_lr'
      elsif @lr.present? && !@lr.can_add_to_manifest?(@manifest)
        flash[:error] = "Unable to add this consignment to trip, check for hold status"
        render :action => 'force_lr'
      elsif @lr.present? && !@manifest.lane.try(:can_lr_consignor_and_consignee_be_selected?, @lr)
        flash[:error] = "Lr's Consignor/Consignee Excluded for this trip Lane"
        render :action => 'force_lr'
      elsif @lr.present? && @manifest.force_add_lr(@lr, current_user, unload_facility_id, params[:dispatch_date], params[:is_direct_pickup_lr])
        flash[:notice] = "Successfully Lr is added"
        redirect_to force_lr_manifest_path(@manifest)
      else
        if params[:lr_id].blank?
          flash[:error] = 'Unable to add Lr.'
        else
          flash[:error] = "Adding LR failed as it may have already been added to other Trip."
        end
        render :action => 'force_lr'
      end
    rescue Exception => e
      flash[:error] = "#{e.message}"
      render :action => 'force_lr'
    end
  end

  def old_lr_sort
    @lrs_count = 0
    @sm_lrs = @manifest.sub_manifests_for_user(current_user, :exit).map{|sm| @lrs_count += sm.lrs.count; {sm.exit_facility_id => sm.lrs.compact}}.compact
  end

  def lr_sort
    
    @next_planned_stop = @manifest.visible_planned_stops.detect{|ps| ps.unload_pending == true}
    @next_planned_stop_facility = @next_planned_stop&.facility.presence || params[:unloaded_at_facility]

    @sm_lrs = @manifest.sub_manifests_for_user(current_user, :exit).where(exit_facility_id: @next_planned_stop_facility&.id).map(&:lrs).flatten 
    @scanned_lrs_audits = @manifest.consignment_scanning_audits.where(manifest_stop_id: @next_planned_stop.id)
    @pending_lrs = @sm_lrs - @scanned_lrs_audits.where(scanned_at_facility: @next_planned_stop_facility&.id).map(&:lr).flatten
  end 

  def record_lr_scanning  
    if params[:lr_number].present?
      number = params[:lr_number]    
      planned_stop = @manifest.visible_planned_stops.detect{|ps| ps.unload_pending == true}

      consignment = current_company.valid_consignment_by_number(number) if number.present? 
      @scanned_lrs_ids = @manifest.consignment_scanning_audits.where(manifest_stop_id: planned_stop.id ,scanned_at_facility: planned_stop.facility&.id).map(&:lr).map(&:id)

      if consignment.blank?
        flash[:error] = "Enter valid Consignment Number"
      elsif @scanned_lrs_ids.present? && @scanned_lrs_ids.include?(consignment.id)
        flash[:error] = "Consignment Number is already scanned"
      else
        if consignment.active_manifest&.id != @manifest.id
           status = ConsignmentScanningAudit::STATUS_WRONG_TRIP_SCAN
           warning = "Consignment Number scanned is part of another Trip"
        elsif @manifest.manifest_lrs.where(lr_id: consignment.id).last.sub_manifest.exit_facility_id != planned_stop&.facility&.id 
           status = ConsignmentScanningAudit::STATUS_WRONG_LOCATION_SCAN
           warning = "Consignment Number is to be unloaded in a other stop."
        else consignment.present?
          original_manifest_id = @manifest.id != consignment.active_manifest&.id ? consignment.active_manifest&.id : nil
          status = ConsignmentScanningAudit::STATUS_CORRECT_SCAN
        end

        @manifest.consignment_scanning_audits.create!(user_id: current_user.id, lr_id: consignment.id, manifest_stop_id: planned_stop&.id, original_manifest_id: original_manifest_id, status: status, scanned_at_facility: planned_stop&.facility&.id, scanned_time: Time.now) 
        if warning.present?
           flash[:notice] = "Successfully scanned Consignment#:#{consignment.number} " + ", #{warning}"
        else
           flash[:notice] = "Successfully scanned Consignment#:#{consignment.number} "        
        end
      end
        redirect_to lr_sort_manifest_path(:manifest_id => @manifest.id)
    end
  end 

  def record_complete_scan_for_manifest_stop
    begin
      if @manifest.record_complete_scan_for_manifest_stop(params, @current_user)
        flash[:notice] = "Scan complete is updated to Manifest Stop"
      end
    rescue Exception => e
      flash[:error] = "Scan complete update is failed : #{e.to_s}"
    end
    redirect_to manifest_path(@manifest)
  end 

  def close_trip_manual
    unless @manifest.challan.blank? && @manifest.try(:provided_service_option).try(:is_self_pickup)
      @challan = @manifest.challan
      @challan.build_transport_order_extension if @challan && @challan.try(:transport_order_extension).blank?
    end
    respond_to do |format|
      format.html
      format.js {render_to_facebox}
    end
  end

  def save_close_trip_manual
    begin
      if @manifest.can_be_close_trip? && @manifest.close_trip_manual(params[:challan], params[:closure_data])
        flash[:notice] = "Trip closed Successfully."
      else
        flash[:error] = "Unable to close trip"
      end
    rescue Exception => e
      flash[:error] = "Trip Can't be closed: #{e.to_s}"
    end
    if flash[:error].present?
      redirect_to manifest_path(@manifest)
    else
      redirect_to :action => "index"
    end
  end

  def record_dock_form 
    render_facebox_block
  end

  def record_dock
    begin
      if @manifest.record_dock_in(params, @current_user)
        flash[:notice] = "Docked event recorded successfully"
      end
    rescue Exception => e
      flash[:error] = "Docking failed : #{e.to_s}"
    end
    redirect_to manifest_path(@manifest)
  end

  def get_dock_list
    _planned_stop = @manifest.planned_stops.where('facility_id = ? OR service_provider_facility_id = ?', params[:location_id], params[:location_id]).last
    _list = _planned_stop.available_dock_list if _planned_stop.present?

    if _list.present?
      render json: {"data"=> _list}
    else
      render json: false
    end

  end

  def vehicle_track
    begin
      return unless @manifest.can_track_manually?
      @manifest.auto_track_manually
      @manifest.create_general_event({description: "Vehicle Track Requested", reported_by: current_user.name, creator_id: current_user.id })
      flash[:notice] = "Vehicle Track Request has been submitted successfully" 
    rescue Exception => e
      flash[:error] = "Vehicle Track Failed: #{e.to_s}"
    end
      redirect_to route_map_manifest_path(:manifest_id => @manifest.id)
  end

  def google_trip_distance
    begin
      if @manifest.can_record_google_api_distance?
         @manifest.google_api_trip_distance(_update=true, _retry=true)
         flash[:notice] = "Google API Trip Distance Re-Computed Successfully."
      else
         flash[:notice] = "Trip cannot able to Re-Compute"
      end
    rescue Exception => e
      flash[:error] = "Trip Can't be Reicompute: #{e.to_s}"
    end
      redirect_to manifest_path(@manifest)
  end

  def email_trip_form
    @email_ids = @manifest.lane.try(:shipper).try(:primary_user).try(:email)
    render_facebox_block
  end

  def email_trip_lr
    if SidekiqWorker.is_worker_active?(GenerateManifestPdfWorker)
      Rails.logger.info("manifest-controller---GeneratePdfSendMailWorker---")
      check_flag = GenerateManifestPdfWorker.perform_async(@manifest.id, params[:email_ids], current_company.id, current_user.id, params[:file_type], params[:attachment_as_link])
      if params[:email_ids].present? && check_flag
        flash[:notice] = "Job was sucessfully submitted to send email request"
      else
        flash[:error] = "Please provide email id"
      end
    else
      Rails.logger.info("manifest-controller---delayed-job---")
      if params[:email_ids].present? && @manifest.delay.generate_pdf_and_send_email([params[:email_ids]].flatten, current_company, current_user, params[:file_type], params[:attachment_as_link])
        flash[:notice] = "Job was sucessfully submitted to send email request"
      else
        flash[:error] = "Please provide email id"
      end
    end
    redirect_to manifest_path(@manifest)
  end

  def email_submanifest_form
    @email_ids = @current_user.try(:email)
    render_facebox_block
  end
  
  def email_submanifest_lrs
    if SidekiqWorker.is_worker_active?(GenerateSubmanifestPdfWorker)
      Rails.logger.info("manifest-controller---GenerateSubmanifestPdfWorker---")
      check_flag = GenerateSubmanifestPdfWorker.perform_async([params[:email_ids]].flatten, current_company.id, current_user.id, @submanifest.id)
      if params[:email_ids].present? && check_flag
        flash[:notice] = "Job was sucessfully submitted to send email request"
      else
        flash[:error] = "Please provide email id"
      end
    else
      Rails.logger.info("manifest-controller---delayed job for submanifest---")
      if params[:email_ids].present? && @submanifest.delay.generate_pdf_and_send_email([params[:email_ids]].flatten, current_company, current_user)
        flash[:notice] = "Job was sucessfully submitted to send email request"
      else
        flash[:error] = "Please provide email id"
      end
    end
    redirect_to manifest_path(@manifest)
  end

  def edit_trip_type
    render_facebox_block
  end

  def edit_eta
    render_facebox_block
  end

  def update_eta
    if @manifest.update_eta_for_active_lrs(params[:manifest].merge({event_location_facility_id: current_user.try(:facility_id)}))
        flash[:notice] = "Successfully changed ETA for all active LRs"
    else
      flash[:notice] = "Trip can't able to update ETA for all active LRs"
    end
    redirect_to manifest_path(@manifest)
end

  def edit_payment_mode
    render_facebox_block
  end

  def update_payment_mode
    _payment_mode = params[:payment_mode]
    _reason_code = params[:consignment_edit_reason_type]
    _reason_notes = params[:reason_notes]
    unless _payment_mode.present? && TransportOrder::PAYMENT_MODE.include?(_payment_mode)
      flash[:error] = "Unknown Payment Mode"
      redirect_to manifest_path(@manifest)
      return
    end
    trip_order = @manifest.trip_order
    if trip_order.present? && trip_order.change_payment_mode!(_payment_mode, _reason_code, _reason_notes,current_user)
      flash[:notice] = "Successfully updated Payment Mode. It may take few minutes to update charges"
    else
      flash[:error] = trip_order&.errors.present? ? trip_order&.errors&.full_messages&.join(",") : "Cannot update Payment Mode"
    end
    redirect_to manifest_path(@manifest)
  end

  def get_deps_incidents
    @deps = @manifest.try(:deps_incidents).includes(:manifest, :deps_incident_details).compact
  end

  def get_temp_deps_summary
    @manifest_deps =  @manifest&.manifest_deps_packages.group(['lr_id', 'deps_type']).count

    @total_shortage, @total_damaged, @total_excess = {}, {}, {}
    @lr_ids = Set[]

    @manifest_deps.each do |lr_id_and_deps_type, count|
       lr_id, deps_type = lr_id_and_deps_type
       @lr_ids.add(lr_id)
       case deps_type
         when DepsIncident::TYPE_SHORTAGE then @total_shortage[lr_id] = count
         when DepsIncident::TYPE_DAMAGED then @total_damaged[lr_id] = count
         when DepsIncident::TYPE_EXCESS then @total_excess[lr_id] = count
       end
    end
    render_facebox_block
  end
  
  def reload_unloaded_lr
    @lr = @manifest.lrs.detect{|lr| lr.id == params[:lr_id].to_i}
    if @manifest.visible_planned_stops.count < 2 && @manifest.visible_planned_stops.detect{|vps| vps if vps.facility_id == @lr.current_location_facility_id}.present?
      @future_planned_stops =[]
    else
      @future_planned_stops = @manifest.visible_planned_stops.map{|vps| [vps.facility.full_name, vps.facility_id ]}
    end
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def reload_unloaded_lr_into_same_trip
    begin
      @manifest.reload_lr(params[:lr_id], params[:manifest][:event_notes], params[:manifest][:unload_facility], current_user.facilities)
      flash[:success] = "Successfully reloaded unloaded consignments into trip "
    rescue Exception => e
      flash[:error] = "unable to reload the consignment"
      flash[:error] = e.to_s
    end
    redirect_to manifest_path(@manifest)
  end

  def create_challan_for_transloading_trip
    @new_trip = @manifest.child_trip
    old_challan = @manifest.challan

    Quote.transaction do
      if @manifest.from_indent? && old_challan.try(:requestable).present?
        @procurement_request = old_challan.requestable.build_new_procurement_request(ignore_number_of_trucks=true)
        @procurement_request.origin_facility_id = nil
        @procurement_request.origin_input  = "#{@new_trip.trip_origin_city}, #{@new_trip.trip_origin_state}"
        @procurement_request.pickup_area   = "#{@new_trip.trip_origin_city}, #{@new_trip.trip_origin_state}"
        @procurement_request.number_of_trucks_required = 1
      else
        @procurement_request = @new_trip.build_new_procurement_request(false)
      end
  
      @procurement_request.can_request_create_responses = false
      @procurement_request.current_user = current_user
      @procurement_request.status = Quote::PROCESSED
      @procurement_request.save!
    end

    @document = @procurement_request.is_full_load? ? current_company.challans.new : current_company.outgoing_lrs.new
    @document.build_transport_order_extension
  end

  def new_transloading_trip_form
    get_truck_lists(@manifest.lane_id)
    render_facebox_block
  end

  def create_transloading_trip
    begin
    if @manifest.create_transloading_manifest(params[:manifest], current_user)
      flash[:notice] = "Successfully created trip."
      redirect_to create_challan_for_transloading_trip_manifest_path(@manifest)
    end
    rescue Exception => e
     flash[:error] =  e.present? ?  e.to_s : "Could not create manifest due to error."
     redirect_to manifest_path(@manifest.id)
    end
  end

  def show_all_sub_manifests
    @related_sms = @manifest.sub_manifests
    render_facebox_block
  end

  def direct_delivery_form
    @lr = @manifest.added_lrs.where(id: params[:lr_id]).last
  end

  def mark_as_direct_delivery
    begin
      @manifest.mark_lr_as_direct_delivery(params, current_user)
      flash[:notice] = "Successfully marked as direct delivery."
      redirect_to  manifest_path(@manifest.id)
    rescue Exception => e
     flash[:error] =  e.present? ?  e.to_s : "Could not mark as direct delivery."
     redirect_to direct_delivery_form_manifest_path(lr_id: params[:lr_id])
    end
  end

  def cancel_direct_delivery
    if @manifest.cancel_lr_direct_delivery(params)
      flash[:notice] = "Successfully cancelled direct delivery."
    else
      flash[:error] =  "Could not cancel direct delivery."
    end
     redirect_to  manifest_path(@manifest.id)
  end

  # bulk unload taking time, if we unload 93 lrs at a time in rail feature(prod issue)
  def bulk_unload_consignment_old_method
    puts "Bulk Unloading started !"
    params[:unload_action] = "Unload"
    params[:pickup_at_time] = Time.now.strftime("%d-%b-%Y %I:%M %p")
    params[:bulk_unload] = true
    manifest_ids = params[:manifest_ids]
    m_id = Manifest.find manifest_ids.first
    @lane = m_id.lane
    puts "***Bulk unloading for MANIFEST IDS : #{manifest_ids} ***"
    manifest_ids.each do |manifest_id|
      m1 = ManifestsController.new
      if SidekiqWorker.is_worker_active?(ManifestLrWorker)
        safe_params =
        if params.is_a?(ActionController::Parameters)
          params.permit!.to_h              # drop strong-param wrapper
        else
          params.to_h
        end
        Rails.logger.info "manifest_lr → Sidekiq queue"
        ManifestLrWorker.perform_async(manifest_id, safe_params, current_user.id)
      else
        Rails.logger.info "manifest_lr → fallback DelayedJob"
        m1.delay.manifest_lr(manifest_id, params, current_user)
      end
      #m1.delay.manifest_lr(manifest_id, params,current_user)
    end
    flash[:notice] = "Unloading is in progress!"
    @manifests = Manifest.where(:status => Manifest::ACTIVE,:lane_id => @lane.id).paginate :per_page => DEFAULT_BULK_UNLOAD_SIZE, :page => params[:page]
    @manifests
    render :action => 'index'
  end

  # used batching for the bulk unload consignment for the quick unload.
  def bulk_unload_consignment
    puts "Bulk Unloading started!"
    params[:unload_action] = "Unload"
    params[:pickup_at_time] = Time.now.strftime("%d-%b-%Y %I:%M %p")
    params[:bulk_unload] = true

    manifest_ids = params[:manifest_ids]
    m_id = Manifest.find(manifest_ids.first)
    @lane = m_id.lane

    puts "*** Bulk unloading for MANIFEST IDS: #{manifest_ids} ***"
    Rails.logger.info "*** Bulk unloading for MANIFEST IDS: #{manifest_ids} ***"
    batch_size = 10  # adjust as needed
    manifest_ids.each_slice(batch_size) do |batch|
      if SidekiqWorker.is_worker_active?(ManifestLrWorker)
        safe_params =
          if params.is_a?(ActionController::Parameters)
            params.permit!.to_h
          else
            params.to_h
          end
        Rails.logger.info "manifest_lr → Sidekiq queue (batch of #{batch.size})"
        # ManifestLrWorker.perform_async(batch, safe_params, current_user&.id)
        batch.each do |manifest_id|
          ManifestLrWorker.perform_async([manifest_id], safe_params, current_user&.id)
        end
      else
        Rails.logger.info "manifest_lr → fallback DelayedJob (batch of #{batch.size})"
        # m1.delay.manifest_lr(batch, params, current_user)
        m1 = ManifestsController.new
        batch.each do |manifest_id|
          m1.delay.manifest_lr(manifest_id, params, current_user)
        end
      end
    end

    flash[:notice] = "Unloading is in progress!"
    @manifests = Manifest.where(status: Manifest::ACTIVE, lane_id: @lane.id).paginate(per_page: DEFAULT_BULK_UNLOAD_SIZE, page: params[:page])
    render :action => 'index'
  end


  def bulk_unload_mrs(manifest_id,params,user=nil)
    puts "---------IN Bulk Unload MRS : ----m_id : #{manifest_id}-------- #{params}-------------------------"
    Rails.logger.info "---------IN Bulk Unload MRS : ----m_id : #{manifest_id}-------- #{params}-------------------------"
    @manifest = Manifest.find manifest_id
    unloaded_at_facility = Facility.find_by_id(params[:manifest][:unloaded_at_facility_id]) if params[:manifest][:unloaded_at_facility_id].present?
    unload_time = params[:manifest][:unload_time].presence
    unload_time = unload_time.present? && Time.zone.parse(unload_time) || Time.current
    unload_delay_reason_id = params[:manifest][:unload_delay_reason_id]
    pickup_attempt = params[:consignments].presence && params[:consignments][:notok].presence && params[:consignments][:notok].values.map{|e_h| e_h[:attempt_at]}.compact.presence || []
    is_seal_intact = 'true' == params[:manifest][:is_seal_intact]
    is_seal_mismatch = 'true' == params[:manifest][:is_seal_mismatch]
    actual_seal_number = params[:manifest][:actual_seal_number]
    dispatch_date = @manifest.last_dispatch_time.presence || unload_time
    is_valid_attempt = !@manifest.is_out_for_pickup? || pickup_attempt.blank? ? true : ((dispatch_date < Time.zone.parse(pickup_attempt.min)) && (Time.zone.parse(pickup_attempt.max) <= (unload_time + 60))) #senthil :- just added 1 minutes 
    is_valid_delay = !@manifest.is_unload_delay_reason_required?(unloaded_at_facility, unload_time, params[:manifest][:unload_delay_reason_id])
    delivery_desc = params[:consignments].present? || @manifest.added_lrs.present?
    @manifest.reload
    is_check_out_pending = @manifest.check_gate_check_out_is_pending(params[:manifest][:unloaded_at_facility_id])
    unload_notes = params[:manifest][:unload_notes].presence
    close_notes = params[:manifest][:close_notes].presence
    if unloaded_at_facility.present? && !is_check_out_pending && dispatch_date <= unload_time && is_valid_attempt && is_valid_delay
          @manifest.raise_seal_number_unload_events(is_seal_intact, is_seal_mismatch, actual_seal_number, unloaded_at_facility.name, unload_time,delivery_desc, false, unload_notes)
          @manifest.reload
          @manifest.manifest_lrs.map(&:lr).map{|lr| @manifest.remove_lr(lr.id) if lr.unconfirmed? } if @manifest.lane_consider_draft_lr? && (params[:unload].blank? || params[:unload][:action] != "Pickup Attempt")
          @manifest.remove_attempted_lrs if @manifest.is_out_for_pickup?
          @manifest.reload
          if (params[:consignments].present? && (params[:consignments][:ok].present? || params[:consignments][:notok].present? || params[:consignments][:un_delivered].present?)) ||
              @manifest.unload_empty_manifest_allowed_at(unloaded_at_facility.id)
            lr_list = if params[:consignments].present?
                        Lr.find((params[:consignments][:ok].present? ? params[:consignments][:ok] : []) +
                                (params[:consignments][:notok].present? ? params[:consignments][:notok].keys : []) +
                                (params[:consignments][:un_delivered].present? ? params[:consignments][:un_delivered].keys : []))
                      else
                        []
                      end
  
            params[:consignments] = {} if params[:consignments].blank?
            params[:unload] = {} if params[:unload].blank?
            flag = @manifest.action_based_unload_lrs(lr_list,unloaded_at_facility,user,false,params[:consignments][:notok].presence || {},unload_time,params[:consignments][:un_delivered].presence || {},params[:unload][:action].presence || "Unload",unload_delay_reason_id,params[:consignments][:loading_finished_at].presence || {},unload_notes,close_notes,params[:bulk_unload])
          end
    else
      @unloadable_mlrs = @manifest.unloadable_manifest_lrs_at(current_user.facility_ids)
    end
  end 
  private


  def multipeg_update_consignee_remove_lr(params)
    # Ensure lr_ids is an array of IDs
    lr_ids = Array(params[:lrs].keys.first)
    lrs = Lr.where(id: lr_ids)  # Query with the correct array format
    # Use find_each for batch processing (good for large datasets)
    lrs.find_each do |lr|
      quote = lr.quote
      facility = quote&.destination_coordinate&.coordinatable
      if facility.present? && quote.present?
        Rails.logger.info "Multileg remove LR Facility: #{facility.inspect}, Quote: #{quote.inspect}"

        contact_user = facility&.contact_user
        begin
          # Efficient update using `update` instead of `update_attributes`
          if lr.update(
              consignee_company_name: quote&.consignee_company_name,
              consignee_company_id: facility&.company_id,
              consignee_address_id: facility&.id,
              consignee_pin: facility&.pin,
              consignee_address_line1: facility&.address_line1,
              consignee_address_line2: facility&.address_line2,
              consignee_address_line3: facility&.address_line3,
              consignee_city: facility&.city,
              consignee_state: facility&.state,
              consignee_name: contact_user&.name,
              consignee_country_code: facility&.contact_user_country_code,
              consignee_phone: facility&.contact_user_phone,
              consignee_email: contact_user&.email,
              consignment_edit_reason_type: "",  # Empty string if not needed
              reason_notes: "",  # Empty string if not needed
              pending_charge_updates: "false"
            )
            Rails.logger.info "Consignee address update successful for LR number multileg: #{lr.number}"
            flash[:notice] = "Consignee address update successful for LR number multileg: #{lr.number}"
          else
            flash[:notice] = "Failed to update consignee address Lrs multileg movements: #{lr.errors.full_messages.join(', ')}"
          end
        rescue ActiveRecord::RecordInvalid => e
          Rails.logger.error "Update failed for LR number multileg: #{e.message}"
          flash[:error] = "Error updating consignee address: #{e.message}"
        rescue StandardError => e
          Rails.logger.error "Unexpected error for LR number multileg: #{e.message}"
          flash[:error] = "Unexpected error occurred. Please try again."
        end
      end
      # Background job for recalculating charges
      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("lanes2-controller---DeleteRecomputeChargesWorker---")
        DeleteRecomputeChargesWorker.perform_in(10.seconds, lr.class.name, lr.id)
        Rails.logger.info("lanes2-controller---delete_and_recompute_charges---")
      else
        lr.send_later(:delete_and_recompute_charges)
      end
    end
  end


  def manifest_lr(manifest_id,params,user)
    puts "MANIFEST ID : #{manifest_id}"
    Rails.logger.info "MANIFEST ID : #{manifest_id}"
    manifest = Manifest.find manifest_id
    params[:id] = manifest.id
    params[:manifest] = {unloaded_at_facility_id: manifest.final_destination_facility_id,unload_time: Time.now.strftime("%d-%b-%Y %I:%M %p")}
    manifest_lrs_list = manifest.lrs
    manifest_lrs_list.each do |lr|
      check_lr = Lr.find lr
      unless ManifestLr::UNLOADED_STATUS_LIST.include?(check_lr.manifest_lrs.first.status)
        puts "LR ID : #{lr}"
        Rails.logger.info "LR ID : #{lr}"
        ok_ids = [lr.id]
        params[:consignments] = {ok: ok_ids, loading_finished_at: {"#{lr.id}" => Time.now.strftime("%d-%b-%Y %I:%M %p")}}
        puts "CHECK PARAMS BEFORE SENDING TO BULK UNLOAD: #{params}"
        Rails.logger.info "CHECK PARAMS BEFORE SENDING TO BULK UNLOAD: #{params}"
        bulk_unload_mrs(manifest_id, params,user)
      end
    end
  end

  def include_arr
    [ :consignor_address, :consignee_address, :holds, :consignment_invoice, :lr_contents,
      { outsourced_from_lr: [:holds, :shipper] }, :current_location_facility, :provided_service, 
      { secondary_transport_orders: :provided_service }, 
      { booked_procurement_response: :service_provider }, :manifest_lrs 
    ]
  end

  def relevant_vo_company_ids(vo)
    ret = []
    ret << vo.service_provider_id if vo.respond_to?(:service_provider_id)
    ret << vo.consignor_company_id if vo.respond_to?(:consignor_company_id)
    ret << vo.consignee_company_id if vo.respond_to?(:consignee_company_id)
    ret.compact
  end

  def get_truck_lists(lane_id=nil)
    truck_lists = @service_provider.serviced_truck_categories_with_attached_vehicles_promoted(current_user)
    @truck_lists = truck_lists.sort_by(&:max_weight).map{|tr| [tr.truck_category.name,tr.truck_category_id]}
    shipper_truck_lists = Lane.find_by_id(lane_id).try(:shipper_truck_categories).to_a if lane_id.present?
    @truck_lists = @truck_lists & shipper_truck_lists if shipper_truck_lists.present?
    @truck_lists.uniq.compact
  end

  def get_service_provider
    @service_provider = current_company
  end

  def get_ids(params_hash)
    params_hash.present? ? params_hash.to_h.find_all{ |e| e[1] == "on"}.collect{ |e| e[0]} : []
  end

  def get_manifest
    @manifest = @service_provider.manifests.find(params[:id])
  end

  def get_sub_manifest
    @submanifest = @manifest.sub_manifests.find(params[:sub_manifest_id])
  end

  def set_print
    @print = params[:print].present? && params[:print] == 'true' ? true : false
  end

  def get_layout
    @print == true ? 'print' : 'application'
  end

  def redirect_to_manifest_show
    flash[:notice] = "Consignments cannot be added/removed now."
    redirect_to manifest_path(@manifest)
  end

  def filter_challans(challans)
    challans.compact.select { |c| [c.shipper_id, c.consignee_company_id, c.consignee_company_id].include?(current_company.id) &&
                                     check_for_valid_secondary_lr(c)}
  end

  def filter_vos(vos)
    vos = vos.compact.map{|vo| vo.is_a?(VehicleOrder) ? vo : vo.requestable}
             .select{ |vo| vo.is_a?(VehicleOrder) }
             .select{|vo| relevant_vo_company_ids(vo).include?(current_company.id)}.uniq
  end

  def filter_manifests(manifests)
    manifests.compact
  end

  def return_challan_status
    status = case params[:type]
    when "Active" then Lr::DISPATCHED
    when "Completed" then Lr::DELIVERED
    when "Scheduled" then Lr::DASHBOARD_STATUS_WO_DISPATCHED_ARRAY
    end
  end

  def set_menu_to_challans
    if shipper?
      set_menu_to_quotes
    else
      super
    end
  end

  def validate_manifest_and_lr_dates?(manifest, event_occurred_date)
    all_dates = []
    date_manifest = manifest.manifest_date
    all_dates.append(date_manifest)
    manifest.lrs.map {|lr| all_dates << lr.events.where(:event_type=> "CREATED").first.occurred_at }
    max_lr_date = all_dates.compact.max
    return true, max_lr_date  if max_lr_date > event_occurred_date
  end

  def validate_lr(lr, error_lrs_count, params_manifest_id)
    Rails.logger.info "validate_lr multileg: #{lr.inspect}, #{params_manifest_id.inspect}"
    manifest = Manifest.find_by_id(params_manifest_id)
    Rails.logger.info "multileg Manifest: #{manifest.inspect}"
    lr_manifest_lane = manifest.try(:lane)
    Rails.logger.info "multileg lane: #{lr_manifest_lane.inspect}"
    if lr.request_id.blank?
      Rails.logger.info "multileg requestid blank"
      error_lrs_count.push(lr.number)
      flash[:notice] = "FAIL: RequestId for Lr not present for multileg movements: #{error_lrs_count.uniq.join(",")}"
      false
    elsif lr_manifest_lane.blank?
      Rails.logger.info "multileg lane blank"
      error_lrs_count.push(lr.number)
      flash[:notice] = "FAIL: Lane for Manifest not present for Lrs multileg movements: #{error_lrs_count.uniq.join(",")}"
      false
    elsif lr_manifest_lane.try(:is_delivery_lane)
      Rails.logger.info "multileg is_delivery_lane blank"
      error_lrs_count.push(lr.number)
      flash[:notice] = "FAIL:Lrs with delivery lanes: #{error_lrs_count.uniq.join(",")}"
      false
    else
      true
    end
  end

  def update_lr_for_multileg_movements(params)
    return unless current_company.name == "MLL M&M INBOUND"
    error_lrs_count = []
    params_manifest_id = params["id"].to_i
    manifest = Manifest.find_by_id(params_manifest_id)
    
    lr_numbers = params.dig(:manifest, :lrs_numbers)&.split(",") unless params[:action] == "add_lrs"
    lr_numbers = params.dig(:lrs).keys  if params[:action] == "add_lrs" ### For + button Add consimt
    Rails.logger.info "LR numbers for multileg: #{lr_numbers}"
    return if lr_numbers.blank?
    lrs = Lr.where("number IN (?)",lr_numbers) unless params[:action] == "add_lrs"
    lrs = Lr.where("id IN (?)",lr_numbers)  if params[:action] == "add_lrs" ### For +btn add_lrs action
    lrs.each do |lr|
      facility = manifest.try(:lane).try(:destination_coordinate).try(:coordinatable)
      if validate_lr(lr, error_lrs_count, params_manifest_id) && facility.present?
          Rails.logger.info "After Validate lr"
          contact_user = facility.try(:contact_user)
          begin
            lr.update_attributes(
              consignee_company_name: facility.try(:name),
              consignee_company_id: facility.try(:company_id),
              consignee_address_id: facility.try(:id),
              consignee_pin: facility.try(:pin),
              consignee_address_line1: facility.try(:address_line1),
              consignee_address_line2: facility.try(:address_line2),
              consignee_address_line3: facility.try(:address_line3),
              consignee_city: facility.try(:city),
              consignee_state: facility.try(:state),
              consignee_name: contact_user.try(:name),
              consignee_country_code: facility.try(:contact_user_country_code),
              consignee_phone: facility.try(:contact_user_phone),
              consignee_email: contact_user.try(:email),
              consignment_edit_reason_type: "",
              reason_notes: "",
              pending_charge_updates: "false"
            )
           Rails.logger.info "Update was successful for LR number multileg: #{lr.number}"
           error_lrs_count.push(lr.number)
           flash[:notice] = "Successfully added Lrs multileg movements: #{error_lrs_count.uniq.join(",")}"
          rescue ActiveRecord::RecordInvalid => e
           error_lrs_count.push(lr.number)
           Rails.logger.error "Update failed for LR number multileg #{error_lrs_count.uniq.join(",")}: #{e.message}"
          end
      end
      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("lanes2-controller---DeleteRecomputeChargesWorker---")
        DeleteRecomputeChargesWorker.perform_in(10.seconds, lr.class.name, lr.id)
        Rails.logger.info("lanes2-controller---delete_and_recompute_charges---")
      else
        lr.send_later(:delete_and_recompute_charges)
      end
    end
  end
end