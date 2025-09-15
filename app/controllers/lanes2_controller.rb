# == Schema Information
#
# Table name: coordinate_pairs
#
#  id                                         :integer          not null, primary key
#  name                                       :string(255)
#  service_provider_id                        :integer
#  origin_coordinate_id                       :integer
#  destination_coordinate_id                  :integer
#  created_at                                 :datetime
#  updated_at                                 :datetime
#  type                                       :string(20)
#  map_distance                               :decimal(12, 3)
#  origin_region_radius                       :integer
#  destination_region_radius                  :integer
#  should_consider_enroute_locations_old_flag :boolean          default(TRUE)
#  customer_contract_id                       :integer
#  creator_company_id                         :integer
#  enroute_location_type                      :string(30)
#  is_service_lane                            :boolean          default(TRUE)
#  is_operation_lane                          :boolean          default(TRUE)
#  any_location_in_origin_city                :boolean          default(FALSE)
#  any_location_in_origin_state               :boolean          default(FALSE)
#  any_location_in_destination_city           :boolean          default(FALSE)
#  any_location_in_destination_state          :boolean          default(FALSE)
#  is_contract_lane                           :boolean
#  is_pickup_lane                             :boolean
#  is_delivery_lane                           :boolean
#  is_line_haul_lane                          :boolean
#  is_outsourced_delivery_lane                :boolean          default(FALSE)
#  is_planner_lane                            :boolean          default(FALSE)
#  trip_level_billing                         :boolean          default(FALSE)
#  consider_permit_hold                       :string(1)
#  shipper_id                                 :integer
#  trip_settlement_required                   :boolean          default(FALSE)
#  origin_city                                :string(50)
#  origin_state                               :string(50)
#  destination_city                           :string(50)
#  destination_state                          :string(50)
#  lane_priority                              :string(32)
#  consider_draft_lr                          :string(255)      default("N")
#  is_round_trip                              :boolean
#  operate_from_pickup_location               :boolean          default(TRUE)
#
# Indexes
#
#  index_coordinate_pairs_on_customer_contract_id  (customer_contract_id)
#  index_coordinate_pairs_on_service_provider_id   (service_provider_id)
#
require 'will_paginate/array'

class Lanes2Controller < DesktopController
  before_action :management_login_required_lane , :except => [:set_distance, :lrs, :planner, :planner_content, :active_manifests, :auto_plan_active_manifests_list, :auto_plan_trip, :consolidate_form,:index,
                                                             :consolidate, :show, :procure_attached_vehicle, :create_trip_form, :create_trip, :attached_vehicles_count_list, :get_schedule_list,
                                                             :all_available_or_booked_vehicles]
  before_action :service_provider_login_required
  before_action :only => [:create_trip_form, :create_trip, :auto_plan_trip] {|c| c.authorize_filter(:can_create_trip) }
  before_action :get_current_company
  before_action :get_service_provider
  before_action :set_second_level_menu_to_corporate_or_vendor, :except => [:lrs, :planner, :active_manifests, :procure_attached_vehicle, :all_available_or_booked_vehicles]
  before_action :set_menu_to_bookings, :only => [:planner, :active_manifests, :procure_attached_vehicle]
  before_action :get_lane, :only => [:show, :audits, :events, :set_distance, :stop_sequence, :rearrange_stop_sequence, :delete_stop_sequence, 
                                     :update_stop_sequence, :active_manifests, :auto_plan_active_manifests_list, :auto_plan_trip, :schedule, :create_cluster_plans, :update_cluster_plans, 
                                     :attached_vehicles_count_list, :procure_attached_vehicle, :create_trip_form, :create_trip, :schedule_index,
                                     :edit_schedule, :delete_schedule, :lane_service_providers, :delete_lane_service_provider, :edit_lane_service_provider, :update_lane_service_provider, :create_lane_service_provider, :all_available_or_booked_vehicles]
  before_action :get_lane_service_providers, :only => [:lane_service_providers, :show]
  before_action :get_my_lane, :only => [:edit, :update, :destory, :edit_lane_origin, :edit_lane_destination, :add_truck_transit_time_form, :add_truck_transit_time, :delete_truck_transit_time, :weight_volume_details,
                                        :check_operation_lane_active_manifests_present]
  before_action :get_lane_type, only: [:index, :new, :edit, :show, :create, :update, :search, :stop_sequence, :update_stop_sequence, :schedule, :add_truck_transit_time, :delete_truck_transit_time,
                                       :add_stops_for_lane, :update_stop, :delete_stop_sequence, :destroy, :edit_lane_origin, :edit_lane_destination, :check_operation_lane_active_manifests_present]
  before_action :check_operation_lane_active_manifests_present, only: [:stop_sequence, :delete_stop_sequence, :update_stop_sequence, :update_stop, :rearrange_stop_sequence]
  before_action :only => [:active_manifests, :lrs, :planner, :auto_plan_active_manifests_list] {|m| m.authorize_filter([:view_planner])}
  before_action :only => [:get_schedule_list, :planner_content] {|m| m.authorize_filter([], skip_check=true)}
  def index
      @lanes = @service_provider.lanes_for(@lane_type).paginate(page: params[:page], per_page: 15)
    #unless @lanes.empty?
    #  initialize_map(@service_provider.facilities)
    #  show_hubs(@service_provider.facilities.map { |f| f.city })
    #  show_lanes(@lanes)
    #end
  end

  def show
    get_lane
  end
  
  def new
    @lane = @service_provider.lanes.build(:enroute_location_type => Lane::NO_ENROUTE_LOCATION,
                                          :is_service_lane       => @lane_type==Lane::SERVICE,
                                          :is_contract_lane      => @lane_type==Lane::CONTRACT,
                                          :is_operation_lane     => @lane_type==Lane::OPERATION)
    @lane.build_lane_services(@service_provider, @lane_type)
    @lane.shipper_id = params[:shipper_id] if params[:shipper_id].present?
    @lane.get_lane_planning_attribute if @lane_type == Lane::OPERATION

    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  
  def create
    attrs = get_lane_params(params[:lane])
    @lane = @service_provider.lanes.new(attrs)
    remove_origin_desination_attrs_if_reqd(params[:lane][:has_origin_attrs], params[:lane][:has_destination_attrs])

    if @lane.save
      build_tags if @lane.user_has_manage_tag_privilege?(current_user) && current_company.shipx_customer.owned_tags.present?
      flash[:notice] = "Successfully created lane."
      redirect_to service_provider_lanes2_path(@service_provider, @lane, view: 'lane', lane_type: params[:lane_type], from_customer: params[:from_customer])
    else
      @lane.build_lane_services(@service_provider, @lane_type)
      render :action => 'new', from_customer: params[:from_customer]
    end
  end

  def edit
    get_my_lane
    @lane.lane_planning_attribute.presence || @lane.build_lane_planning_attribute
    @lane.build_lane_services(@service_provider, @lane_type)

    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end


  def audits
    lane_audits =  @lane.audits.descending.limit(5)
    last_created_date = lane_audits.present? ? lane_audits.last.try(:created_at) : Date.today
    association_audits = @lane.associated_audits.where("created_at >= ?",last_created_date) if last_created_date.present? || []
    @audits = (lane_audits+association_audits).sort_by(&:created_at).reverse
    render_facebox_block
  end

  def events
    @is_paginate_required = true
    @events =  @lane.events.order('created_at DESC').paginate(page: params[:page], per_page: 20)
    render_facebox_block
  end

  def update
    get_my_lane
    attrs = get_lane_params(params[:lane])
    build_tags if @lane.user_has_manage_tag_privilege?(current_user) && current_company.shipx_customer&.owned_tags.present?
    is_orig_or_dest_update = params[:udpate_orig_or_dest]=='true' ? true : false
    can_edit_lane = is_orig_or_dest_update ? !@lane.active_manifests.present? : true

    if can_edit_lane && @lane.save_lane_and_update_lane_services(attrs, params[:controller], is_orig_or_dest_update)
      flash[:notice] = "Successfully updated lane."
      if is_orig_or_dest_update
        redirect_to edit_service_provider_lanes2_path(@service_provider, @lane, lane_type: params[:lane_type], from_customer: params[:from_customer])
      else
        redirect_to service_provider_lanes2_path(@service_provider, @lane, view: 'lane', lane_type: params[:lane_type], from_customer: params[:from_customer])
      end
    else
      flash[:error] = "Please close active manifests before changing the stops" if is_orig_or_dest_update && @lane.active_manifests.present?
      @lane.reload if is_orig_or_dest_update
      @lane.build_lane_services(@service_provider, @lane_type)
      render :action => 'edit', from_customer: params[:from_customer]
    end
  end

  def build_tags
    @lane.create_consignor_included_tag_relationships(current_company, params[:consignor_included_tags])
    @lane.create_consignor_excluded_tag_relationships(current_company, params[:consignor_excluded_tags])
    @lane.create_consignee_included_tag_relationships(current_company, params[:consignee_included_tags])
    @lane.create_consignee_excluded_tag_relationships(current_company, params[:consignee_excluded_tags])
  end
  
  def destroy
    get_my_lane
    shipper_id = @lane.shipper_id
    if @lane.can_deactivate_lane_for(@lane_type)
      @lane.deactivate_lane(@lane_type)
      flash[:notice] = "Successfully destroyed lane."
    else
      flash[:notice] = "Lane deletion failed as it associated with active manifest/consignment."
    end
    if params[:from_customer].to_s == "true"
      redirect_to transporters_partners_path(:shipper_id =>shipper_id)
    else
      redirect_to service_provider_lanes2_index_path(@service_provider, lane_type: @lane_type)
    end
  end

  def set_distance
    get_lane 
    d = params[:distance].to_f
    @lane.update_attribute(:map_distance, d)
  end

  def stop_sequence
    get_lane
    @stop_sequences = @lane.static_route.try(&:sorted_stop_sequences)
  end

  def rearrange_stop_sequence
    get_lane
    stop_sequences = @lane.static_route.sorted_stop_sequences
    stop_sequences.each do |stop_sequence|
      if position = params[:stop_sequence_table].index(stop_sequence.id.to_s)
        stop_sequence.update_attribute(:position, position + 1) unless stop_sequence.position == position + 1
      end
    end
    render :nothing => true, :status => 200
  end

  def delete_stop_sequence
    get_lane
    @stop_sequence = @lane.static_route.stop_sequences.find(params[:stop_sequence_id])
    if @stop_sequence.remove_from_list && @stop_sequence.destroy
      flash[:notice] = "Successfully removed the stop."; 
    else
      flash[:error] = "Failed to remove the stop."
    end
    redirect_to stop_sequence_service_provider_lanes2_path(@service_provider, @lane, lane_type: @lane_type, from_customer: params[:from_customer])
  end

  def update_stop_sequence
    get_lane
    static_route_params =  params[:lane][:static_route_attributes] if params[:lane].present?
    if static_route_params.present? && @lane.static_route.update_attributes(static_route_params)
      flash[:notice] = "Successfully updated stops.";
    else
      flash[:error] = "Failed to update stops."
    end
    redirect_to service_provider_lanes2_path(@service_provider, @lane, view: 'lane', lane_type: @lane_type, from_customer: params[:from_customer])
  end

  def lrs
    get_lane
    @lrs = @lane.all_eligible_lrs(current_user)
    @manifest = @lane.manifests.new()
  end

  def create_trip_form
    lr_ids  = (params[:lrs].to_h.map{|h| h[0] if h[1] == "on"}.compact if params[:lrs].present?)
    @at_or_av_vehicle = current_company.created_vehicle_availabilities.find_by_id(params[:available_vehicle_id]) if params[:available_vehicle_id].present?
    @vehicle = Vehicle.find_by_id(@at_or_av_vehicle&.vehicle_id) if @at_or_av_vehicle.present?
    @challan = current_company.challans.build(service_lane_id: @lane.id)
    @lrs = current_company.lrs.where(id: lr_ids).all if lr_ids.present?    
    @challan.assign_attributes({truck_category_id: @vehicle.try(:truck_category_id), vehicle_id: @vehicle.try(:id), service_provider_id: @at_or_av_vehicle.try(:service_provider_id),
                                driver1_id: @at_or_av_vehicle.try(:driver_id)}) if @at_or_av_vehicle.present?
    render_facebox_block
  end

  def create_trip
    @manifest = @lane.manifests.build(params[:manifest])
    begin
     ActiveRecord::Base.transaction do
        if @manifest.add_lr_and_procure_from_planner_and_save(current_user, params[:lr_ids], params[:challan])
            update_lr_for_multileg_movements(params)
          flash[:notice] = create_safe_text_with_link("Successfully created Trip", @manifest.number, manifest_path(@manifest))
        else
          flash[:error] = "Unable to Create Trip"
        end
      end
    rescue Exception => e
      flash[:error] = e.message
    end
    if params[:page_type] == "new_trip"
      redirect_to new_planner_content_service_provider_lanes2_path(service_provider_id: current_company, id: @lane.id, page_type: params[:page_type])
    else
      redirect_to lrs_lanes2_path(@lane)
    end
  end

  def lane_service_providers
    @lane_service_providers
    get_lane
  end

  def add_service_provider
    @lane_service_provider = LaneServiceProvider.new
    get_lane
    render_facebox_block
  end

  def create_lane_service_provider
    lane_service_providers = @lane.lane_service_providers.build(params[:lane_service_provider])
    begin
      if lane_service_providers.save
        flash[:notice] = "Successfully Added Service Provider"
      else
        flash[:error] = "Unable to add Service Provider"
      end
    rescue Exception => e
      flash[:error] = e.message
    end
    redirect_to lane_service_providers_service_provider_lanes2_path(from_customer: params[:from_customer])
  end

  def update_lane_service_provider
    lane_service_provider_params =  params[:lane] if params[:lane].present?
    if lane_service_provider_params.present? && @lane.update_attributes(lane_service_provider_params)
      flash[:notice] = "Successfully updated service providers.";
    else
      flash[:error] = "Failed to update service providers."
    end
    redirect_to service_provider_lanes2_path(@service_provider, @lane, view: 'lane', lane_type: @lane_type, from_customer: params[:from_customer])
  end

  def delete_lane_service_provider
    @lane_service_provider = params[:lane_service_provider_id].present? ? @lane.lane_service_providers.find(params[:lane_service_provider_id]) : nil
    if @lane_service_provider.destroy
      flash[:notice] = "Successfully removed the service provider.";
    else
      flash[:error] = "Failed to remove the service provider."
    end
    redirect_to lane_service_providers_service_provider_lanes2_path(:id => @lane.id, :service_provider_id => @service_provider.id, lane_type: params[:lane_type], from_customer: params[:from_customer])
  end

## Commenting out consolidate/deconsolidate related code ##
  # def consolidate_form
  #   get_lane
  #   lr_ids = (params[:lrs].map{|h| h[0] if h[1] == "on"}.compact if params[:lrs].present?) || []
  #   @lr_ids_str = lr_ids.join(',');
  #   @parent_lr = Lr.build_parent_lr(@lane, @service_provider)

  #   first_lr = Lr.find_by_id(lr_ids.first)
  #   if first_lr.present?
  #     @parent_lr.service_id = first_lr.service_id
  #     @parent_lr.provided_service_option_id = first_lr.provided_service_option_id
  #     @parent_lr.truck_category_id = first_lr.truck_category_id
  #   end
  #   @parent_lr
  #   render_facebox_block
  # end

  # def consolidate
  #   get_lane
  #   lr_ids = params[:lr_ids][:ids].split(',') || [] 
  #   parent_lr = Lr.new(params[:lr])
  #   begin
  #     parent_lr.add_lrs(lr_ids.map{|i| Lr.find(i)})
  #     flash[:notice] = "Update Successful" 
  #   rescue Exception => e
  #     flash[:error] = "Exception : #{e.to_s}"
  #   end

  #   redirect_to lrs_lane_path(@lane)
  # end

  def attached_vehicles_count_list
    @count_list = {}
    if has_privilege?(:procure_against_manifest) || has_privilege?(:create_challan_against_trip)
      query = current_company.created_vehicle_availabilities.where('status in (?)', [VehicleAvailability::BOOKED, VehicleAvailability::AVAILABLE]).
      where('available_at_facility_id in (?) OR available_at_city in (?) OR available_at_state in (?)', current_user.facilities.map(&:id).uniq, current_user.subscribed_cities, current_user.subscribed_states).
      joins(vehicle: :attached_vehicles).where("service_receiver_id = ? AND starts_at <= ? AND ends_at >= ?", current_company_id, Time.now, Time.now - 1.day)
      unless @lane.is_line_haul_lane
        query = query.where("attached_vehicles.facility_id in (?) ", current_user.facilities.map(&:id).uniq)
      end
      if @lane.is_pickup_lane
        query = query.where("attached_vehicles.is_pickup_vehicle = ?", true)
      elsif @lane.is_delivery_lane
        query = query.where("attached_vehicles.is_delivery_vehicle = ?", true)
      elsif @lane.is_feeder_lane
        query = query.where("attached_vehicles.is_feeder_vehicle = ?", true)
      else
        query = query.where("attached_vehicles.is_line_haul_vehicle = ?", true)
      end
      query.group_by{|va| [va.truck_category_id, va.truck_category&.name]}.map{|k,v|  @count_list[k] = v.group_by(&:status)}
      @available_vehicle_count = 0
      @assigned_count          = 0
      @count_list.map{|tc, v_count| @available_vehicle_count = @available_vehicle_count + (v_count[VehicleAvailability::AVAILABLE].presence || []).map(&:id).size; @assigned_count = @assigned_count + (v_count[VehicleAvailability::BOOKED].presence || []).map(&:id).size  }
    end
    respond_to do |format|
      format.js
    end
  end

  def procure_attached_vehicle    
    @truck_category, @status = TruckCategory.find_by_id(params[:tc_id].to_i), params[:status]
    @vehicle_availabilities = current_company.created_vehicle_availabilities.where('status in (?)', params[:status]).
                           where('available_at_facility_id in (?) OR available_at_city in (?) OR available_at_state in (?)', current_user.facilities.map(&:id).uniq, current_user.subscribed_cities, current_user.subscribed_states).
                           joins(vehicle: :attached_vehicles).where("vehicle_availabilities.truck_category_id = ? AND service_receiver_id = ? AND starts_at <= ? AND ends_at >= ?", params[:tc_id].to_i, current_company_id, Time.now, Time.now - 1.day)
    unless @lane.is_line_haul_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.facility_id in (?) ", current_user.facilities.map(&:id).uniq)
    end
    if @lane.is_pickup_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_pickup_vehicle = ?", true)
    elsif @lane.is_delivery_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_delivery_vehicle = ?", true)
    elsif @lane.is_feeder_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_feeder_vehicle = ?", true)
    else
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_line_haul_vehicle = ?", true)
    end
    respond_to do |format|
      format.js
    end    
  end

  def all_available_or_booked_vehicles
    @status = params[:status]
    @vehicle_availabilities = current_company.created_vehicle_availabilities.where('status in (?)', params[:status]).
                           where('available_at_facility_id in (?) OR available_at_city in (?) OR available_at_state in (?)', current_user.facilities.map(&:id).uniq, current_user.subscribed_cities, current_user.subscribed_states).
                           joins(vehicle: :attached_vehicles).where("service_receiver_id = ? AND starts_at <= ? AND ends_at >= ?", current_company_id, Time.now, Time.now - 1.day)
    unless @lane.is_line_haul_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.facility_id in (?) ", current_user.facilities.map(&:id).uniq)
    end
    if @lane.is_pickup_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_pickup_vehicle = ?", true)
    elsif @lane.is_delivery_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_delivery_vehicle = ?", true)
    elsif @lane.is_feeder_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_feeder_vehicle = ?", true)
    else
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.is_line_haul_vehicle = ?", true)
    end
    respond_to do |format|
      format.js
    end
  end

  def planner
    @operation_type = params[:operation_type].presence || 'is_pickup_lane'
      shipper_id = params[:shipper_id].to_i if params[:shipper_id].present?
      f = Facility.find_by_id(params[:facility_id].to_i) if params[:facility_id].present?
      @stop = Facility.find_by_id(params[:stop_id]) if params[:stop_id].present?
      org_coordinates = [f.coordinate.try(:id), f.inventory_facility.try(:coordinate).try(:id), f.subscribed_facility_coordinates_ids].flatten.uniq.compact if f.present?
      company_group_lane_id = params[:company_group_id].to_i if params[:company_group_id].present?
      @lanes = current_user.planner_lanes(@operation_type.to_sym, shipper_id, org_coordinates, @stop, company_group_lane_id)
  end

  def new_planner
    @searched_lane = params[:q] if params[:q].present?
    @operation_type = params[:operation_type].presence || 'is_pickup_lane'
    shipper_id = params[:shipper_id].to_i if params[:shipper_id].present?
    facility = Facility.find_by_id(params[:facility_id].to_i) if params[:facility_id].present?
    @stop = Facility.find_by_id(params[:stop_id]) if params[:stop_id].present?
    org_coordinates = [facility.coordinate.try(:id), facility.inventory_facility.try(:coordinate).try(:id), facility.subscribed_facility_coordinates_ids].flatten.uniq.compact if facility.present?
    company_group_lane_id = params[:company_group_id].to_i if params[:company_group_id].present?
    @lanes = current_user&.planner_lanes(@operation_type.to_sym, shipper_id, org_coordinates, @stop, company_group_lane_id, @searched_lane)
    @lanes = @lanes.paginate(page: params[:page], per_page: 30)
    @lanes
  end  

  def new_planner_content
    get_lane
    @lrs = @lane.all_eligible_lrs(current_user).sort_by(&:created_at).reverse

    if params[:lrs].present? && params[:lrs][:numbers].present?
      searched_lr = params["lrs"][:numbers].strip.split(/\s*[,;]\s* | \s{2,} | \t | [\r\n]+ /x)
      @lrs = case params[:theme]
             when 'LR No.'
               @lrs.select{|lr| searched_lr.include? lr.number}
             when 'DO No.'
               @lrs.select{|lr| (lr.consignment_invoice.pluck(:delivery_order_number) & searched_lr).any? }
             when 'Inv Ref No.'
               @lrs.select{|lr| (lr.contents.pluck(:inventory_reference) & searched_lr).any?}
             when 'Inv No.'
               @lrs.select{|lr| (lr.invoice_number.to_s.split(",").map(&:strip) & searched_lr).any?}
             end
    else
      @lrs = @lrs.paginate(page: params[:lrs_page], per_page: 10)
    end

    @manifests = @lane.active_manifests.sort_by(&:created_at).reverse
    @manifest_count = @manifests.count
    if params[:trip_number].present?
      searched_manifest = params[:trip_number].strip.split(/\s*[,;]\s* | \s{2,} | \t | [\r\n]+ /x)
      @manifests = @manifests.select{|lr| searched_manifest.include? lr.number}
    end

    @manifests = @manifests.paginate(page: params[:manifests_page],  per_page: 10)

    # Need to render this on both page_type => new_trip(manifest with fresh object)/existing_trip(initially  it is fresh obj after selection of manifest then fresh manifest will be replaced by selected manifest)
    @manifest = @lane.manifests.new()
  end

  def planner_content
    get_lane
    @data = @lane.fetch_planner_data(current_user)
    respond_to do |format|
      format.js
    end
  end

  def weight_volume_details
     @lrs = @lane.all_eligible_lrs(current_user, Time.current)
     @lrs_weight = @lrs.map { |lr| lr.weight_in_kgs.to_f}.sum
     @lrs_volume = @lrs.map { |lr| lr.volume_in_cft.to_f}.sum
     weight_volume_hash = @lrs.map do |lr|
       lr.weight_and_volume_by_product_category
     end
      @total_weight_volume = weight_volume_hash.each_with_object({}) do |h, new_hash|
      new_hash.merge!(h) { |_, v1, v2|  v1.zip(v2).map(&:sum) }
    end
     @total_weight_volume
     render_facebox_block
  end

  def fetch_service_option_list
    id = params[:id]
    lane = Lane.find_by_id id if id.present? &&  id!="lanes2"
    l = lane.present? ? lane : @service_provider.lanes.build
    if params[:service_type] == 'ftl'
      service_option_list = l.lane_sp_ftl_service_option_list
    else
      service_option_list = l.all_service_option_list
    end     
    if !service_option_list.blank?
      render json: service_option_list
    else
      render json:  false
    end
  end

  def create_cluster_plans
    @lane_plan = @lane.get_lane_planning_attribute
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update_cluster_plans
    @lane_plan = @lane.get_lane_planning_attribute
    if @lane.save_or_update_lane_planning_attribute!(params[:lane_planning_attribute])
      flash[:notice] = "Successfully updated the cluster plan"
      redirect_to service_provider_lanes2_path(@service_provider, @lane, view: 'lane')
    else
      render :action => 'create_cluster_plans.html.erb'
    end
  end

  def active_manifests
    @manifests = @lane.active_manifests.paginate(page: params[:page])
    #render_facebox_block
    render 'manifests/index'
  end

  def auto_plan_active_manifests_list
    @manifests = @lane.active_manifests.where(is_confirmed: false)
    truck_lists = @service_provider.serviced_truck_categories_with_attached_vehicles_promoted(current_user)
    @truck_lists = truck_lists.map{|tr| [tr.truck_category.name,tr.truck_category_id]}
    @max_limit = @lane.try(:lane_planning_attribute).try(:no_of_vehicles).to_i
    render_facebox_block
  end

  def auto_plan_trip
    manifest_truck_category_list = params["manifest_truck_category_list"].try(:values).presence || []
    appointment_slot = params["manifest"].try(:[], "appointment_slot_id").presence || ""
    manifest_date = params[:manifest_date].try(:[],:date_and_time).try(:to_datetime).presence || Time.current
    @lane.plan_trips(params[:trips], current_user, manifest_truck_category_list, manifest_date, appointment_slot)
    flash[:notice] = "Successfully submitted for Route Planning."    
    redirect_to_referer_or_default planner_service_provider_lanes2_index_path
  end

  def schedule_index
    render_facebox_block
  end

  def edit_schedule
    @origin_schedule = @lane.stop_schedules.where(stop_type: StopSchedule::ORIGIN, schedule_code: params[:schedule_code]).presence

    @destination_schedule = @lane.stop_schedules.where(stop_type: StopSchedule::DESTINATION, schedule_code: params[:schedule_code]).presence

    @stop_schedules = @lane.stop_sequences.order(:position).map { |stop_sequence|
      @lane.stop_schedules.where(stop_type: StopSchedule::STOP, stop_id: stop_sequence.id, schedule_code: params[:schedule_code]).presence ||
        @lane.stop_schedules.build(stop_type: StopSchedule::STOP, stop_id: stop_sequence.id)
    }
    render_facebox_block
  end

  def schedule
    lane_attrs = get_and_set_schedule_attrs(params) if request.put?
    if request.put? && @lane.update_attributes(lane_attrs)
      flash[:notice] = "Schedule saved"
      render action: 'show', lane_type: @lane_type
    else
      @origin_schedule = @lane.stop_schedules.where(stop_type: StopSchedule::ORIGIN, schedule_code: params[:schedule_code]).presence ||
                           @lane.stop_schedules.build(stop_type: StopSchedule::ORIGIN)

      @destination_schedule = @lane.stop_schedules.where(stop_type: StopSchedule::DESTINATION, schedule_code: params[:schedule_code]).presence ||
                                @lane.stop_schedules.build(stop_type: StopSchedule::DESTINATION)

      @stop_schedules = @lane.stop_sequences.order(:position).map { |stop_sequence|
        @lane.stop_schedules.where(stop_type: StopSchedule::STOP, stop_id: stop_sequence.id, schedule_code: params[:schedule_code]).presence ||
          @lane.stop_schedules.build(stop_type: StopSchedule::STOP, stop_id: stop_sequence.id)
      }
      render_facebox_block
    end
  end

  def delete_schedule
    @lane.stop_schedules.where(schedule_code: params[:schedule_code]).map(&:destroy)
    redirect_to service_provider_lanes2_path(@service_provider, @lane, lane_type: @lane_type) 
  end

  # def search
  #   @search_result = true
  #   @display_query = params[:q].to_s.strip
  #   if @display_query.length > 3
  #     _type = @lane_type.try(&:downcase).try(&:to_s)
  #     lanes = Lane.where("service_provider_id = ? ", current_company.id).
  #                         where("name like ?", "%#{@display_query}%")
  #     lanes = lanes.where(is_service_lane: true) if _type == "service"
  #     lanes = lanes.where(is_operation_lane: true) if _type == "operation"
  #     lanes = lanes.where(is_contract_lane: true) if _type == "contract"
  #     lanes = lanes.limit(DEFAULT_SEARCH_PAGE_SIZE)
  #     if lanes.blank?
  #       q = params[:q]
  #       query = "(service_provider:#{current_company.id})"
  #       query = query +" AND (#{q}) AND (#{_type})" if q.present?
  #       search = ActsAsXapian::Search.new([Lane], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
  #       lanes = search.results.collect { |result| result[:model] }.compact
  #       lanes = lanes.select(&:is_service_lane) if _type == "service"
  #       lanes = lanes.select(&:is_operation_lane) if _type == "operation"
  #       lanes = lanes.select(&:is_contract_lane) if _type == "contract"
  #     end
  #     @lanes = lanes.to_a.flatten.compact.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
  #   else
  #     @lanes = [].paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
  #   end
  #   render :action => 'index'
  # end



  def search
    @search_result = true
    @display_query = params[:q].to_s.strip
    if @display_query.length > 1
      _type = @lane_type.try(&:downcase).try(&:to_s)
      lanes = Lane.where("service_provider_id = ? ", current_company.id).
                          where("name like ?", "%#{@display_query}%")
      lanes = lanes.where(is_service_lane: true) if _type == "service"
      lanes = lanes.where(is_operation_lane: true) if _type == "operation"
      lanes = lanes.where(is_contract_lane: true) if _type == "contract"
      lanes = lanes.limit(DEFAULT_SEARCH_PAGE_SIZE)
     # if lanes.blank?
      #  q = params[:q]
       # query = "(service_provider:#{current_company.id})"
        #query = query +" AND (#{q}) AND (#{_type})" if q.present?
       # search = ActsAsXapian::Search.new([Lane], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
       # lanes = search.results.collect { |result| result[:model] }.compact
        #lanes = lanes.select(&:is_service_lane) if _type == "service"
        #lanes = lanes.select(&:is_operation_lane) if _type == "operation"
        #lanes = lanes.select(&:is_contract_lane) if _type == "contract"
      #end
      @lanes = lanes.to_a.flatten.compact.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    else
      @lanes = [].paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    end
    render :action => 'index'
  end


  def add_stops_for_lane
    get_lane
    respond_to do |format|
      format.js { render_to_facebox }
    end
  end

  def update_stop
    get_lane
    stop_attrs = params["lane"]["static_route_attributes"]["stop_sequences_attributes"] if params["lane"]["static_route_attributes"].present?
    if stop_attrs.present?
      stop_attrs.each do |key, value|
        if value["facility_name"].present?
          @lane.try(:add_stop, value)
        end
      end
    end
    redirect_to stop_sequence_service_provider_lanes2_path(@service_provider, @lane, lane_type: @lane_type, from_customer: params[:from_customer])
  end

  def get_lane_params(attrs)
    add_enroute_type(attrs)
    attrs[:company_group_id] = nil if params[:single_shipper].present?
    attrs[:shipper_id] = nil if params[:company_group].present?
    attrs[:origin_coordinatable_str] = attrs[:origin_coordinatable_str] == 'region' ? "Region|#{attrs[:origin_coordinatable_str_region]}" : attrs[:origin_coordinatable_str] == 'city' ? "City|#{get_city_id_by_state(attrs[:origin_coordinatable_str_city].split(','))}" : attrs[:origin_coordinatable_str] == 'state' ? "State|#{get_capital_city_id_by_state(attrs[:origin_coordinatable_str_state])}" : attrs[:origin_coordinatable_str] == 'circle' ? "Circle|#{attrs[:origin_coordinatable_str_circle].present? ? attrs[:origin_coordinatable_str_circle].split("|").last : ''}" : attrs[:origin_coordinatable_str_facility]

    attrs[:destination_coordinatable_str] = attrs[:destination_coordinatable_str] == 'region' ? "Region|#{attrs[:destination_coordinatable_str_region]}" : attrs[:destination_coordinatable_str] == 'city' ? "City|#{get_city_id_by_state(attrs[:destination_coordinatable_str_city].split(','))}" : attrs[:destination_coordinatable_str] == 'state' ? "State|#{get_capital_city_id_by_state(attrs[:destination_coordinatable_str_state])}" : attrs[:destination_coordinatable_str] == 'circle' ? "Circle|#{attrs[:destination_coordinatable_str_circle].present? ? attrs[:destination_coordinatable_str_circle].split("|").last : ''}" : attrs[:destination_coordinatable_str_facility]
    attrs.delete('origin_coordinatable_str_facility')
    attrs.delete('origin_coordinatable_str_city')
    attrs.delete('origin_coordinatable_str_state')
    attrs.delete('origin_coordinatable_str_region')
    attrs.delete('destination_coordinatable_str_region')
    attrs.delete('destination_coordinatable_str_facility')
    attrs.delete('destination_coordinatable_str_city')
    attrs.delete('destination_coordinatable_str_state')
    return attrs
  end

  def add_enroute_type(attrs)
    if attrs[:static_route_attributes] && attrs[:static_route_attributes][:to_be_created]=="true"
      attrs[:enroute_location_type] = Lane::SPECIFIC_ENROUTE_LOCATIONS 
    elsif attrs[:static_route_attributes] && attrs[:static_route_attributes][:to_be_created]=="false"
      attrs[:enroute_location_type] = Lane::NO_ENROUTE_LOCATION
    end
  end

  def get_city_id(c_name)
    city = City.find_by_name(c_name)
    return city.id if city.present?
  end

  def get_city_id_by_state(city_state)
    c_name = city_state.first.present? ? city_state.first.strip : ""
    if city_state.count > 1
      s_name = city_state.last.present? ? city_state.last.strip : ""
      city = City.where(name: c_name, state: s_name).present? ? City.where(name: c_name, state: s_name).first : nil
    else
      city = City.find_by_name(c_name)
    end
    return city.id if city.present?
  end

  def get_capital_city_id_by_state(s_name)
    return nil if s_name.blank?
    cap_city = State.find_by_name(s_name).get_capital_city
    return cap_city.id if cap_city.present?
  end

  def can_destroy_lane?(lane_id)
    Manifest.where(lane_id: lane_id, status: 'active').blank? && TransportOrder.where(lane_id: lane_id).where('state NOT IN (?)', ['created', 'dispatched']).blank?
  end

  def get_schedule_list
    lane = Lane.find(params[:lane_id])
    list = lane.stop_schedules.map{|ss| [ss.schedule_code, ss.schedule_code]}.uniq
    list << [Manifest::ADHOC, ""]

    if list.present?
      render json: {"selected"=>lane.get_closest_schedule_code, "data"=>list}
    else
      render json: false
    end
  end

  def edit_lane_origin
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def edit_lane_destination
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def add_truck_transit_time_form
     @lane_service = @lane.lane_services.where(id:  params["lane_service_id"]).last
     @lane_service.lane_truck_types.build if @lane_service.lane_truck_types.blank?
     render_facebox_block
  end

  def add_truck_transit_time
    @lane_service = @lane.lane_services.where(id: params["ln_service_id"]).last
    begin
    if @lane_service.update_truck_type_transit_time(params[:lane_service])
      flash[:notice] = " Truck transit time updated Successfully ."
      redirect_to service_provider_lanes2_path(@service_provider, @lane, view: 'lane', lane_type: "Service")
    end
    rescue Exception => e
      _msg = e.present? ?  e.to_s : "Unable to update truck transit time ."
      flash[:error] = _msg
      redirect_to add_truck_transit_time_form_service_provider_lanes2_path(lane_service_id:  @lane_service.try(:id))
    end
  end

  def delete_truck_transit_time
     lane_service = @lane.lane_services.where(id: params[:ln_service_id]).last
     lane_service.lane_truck_types.where(id: params[:lane_truck_type_id] ).map(&:destroy)
     redirect_to add_truck_transit_time_form_service_provider_lanes2_path(lane_service_id:  params["ln_service_id"])
  end

  def fetch_appointment_slots
    company_ids = [@service_provider.id, params[:shipper_id], CompanyGroup.find_by_id(params[:company_group_id]).try(:companies).to_a.map(&:id)].flatten.uniq.select(&:present?)

    slots = AppointmentSlot.get_all_appointment_slots_only_for(company_ids)
    slots.present? ? (render json: slots) : (head :ok)
  end

  private

  def get_lane_service_providers
    @lane_service_providers = @lane.lane_service_providers.order(:priority)
  end

  def management_login_required_lane
    if current_user.try(:is_tt?)
      admin_management_login_required
    elsif params[:lane_type] == Lane::CONTRACT && !current_user.is_management
      has_privilege?(:can_manage_lane) ? true  : customer_management_login_required
    else
      current_user.is_management ? customer_management_login_required : has_privilege?(:can_manage_lane) ?  true : customer_management_login_required
    end
  end

  def get_and_set_schedule_attrs(attrs)
    attrs[:lane][:stop_schedules_attributes].values.each do |rec|
      rec["schedule_code"] = attrs[:schedule_code]
    end
    return attrs[:lane]
  end

  def get_lane_type
    @lane_type = params[:lane_type].presence || Lane::OPERATION 
  end

  def get_lane
    if (@lane.present?) 
      return @lane
    end

    lane = Lane.find(params[:id])
    if lane.accessable?(current_company.id)
      @lane = lane
    end

    if @lane.blank?
      flash[:error] = 'No such lane was found'
      redirect_to_referer_or_default(dashboard_path)
    end
  end

  def get_my_lane
    get_lane
    if (@lane.blank? || !@lane.can_edit?(current_company)) then 
      flash[:error] = 'You donot have rights to modify this lane'
      redirect_to_referer_or_default(dashboard_path)
    end
  end

  def check_operation_lane_active_manifests_present
    get_lane
    if @lane_type == "Operation" && @lane.active_manifests.present?
      flash[:error] = "Please close active manifests before changing the stops"
      redirect_to service_provider_lanes2_index_path(@service_provider, lane_type: @lane_type)
    end
  end

  def get_service_provider 
    @service_provider_id = params[:service_provider_id].try(:to_i) || current_company.id

    if (@service_provider_id == current_company.id) && 
          (current_company.is_a?(ServiceProvider))
      @service_provider = current_company
      @vendor = false
    else
      @service_provider = current_company.vendors.find_by_id(@service_provider_id)
      @partner = @service_provider
      @vendor = true
    end

    if (@service_provider.blank?) then 
      flash[:notice] = "You don't have access to this page"
      redirect_to_referer_or_default(dashboard_path)
    elsif (@service_provider_id != current_company.id) 
      lane_id = params[:id].try(:to_i) 
#      if lane_id.blank? 
#          flash[:error] = 'You can operate only in the context of a lane'
#          redirect_to_referer_or_default(dashboard_path)
#      else
      unless lane_id.blank?
        lane = Lane.find_by_id(lane_id) 
        if (lane.blank?) then 
          flash[:error] = 'No such lane was found'
          redirect_to_referer_or_default(dashboard_path)
        elsif (!lane.accessable?(current_company.id))
          flash[:notice] = "You don't have access to this page"
          redirect_to_referer_or_default(dashboard_path)
        else 
          @lane = lane
        end
      end
    end
  end

  def get_current_company
    @current_company = current_company
  end


  def set_second_level_menu_to_corporate_or_vendor
    @show_second_level_menu = true
    @selected_nav_link = (@vendor == true ? "vendors" : "service_provider")
  end

  def remove_origin_desination_attrs_if_reqd (origin_flag, destination_flag)
    delete_all_origin_attrs = origin_flag.blank? || origin_flag != "true"
    delete_all_destination_attrs = destination_flag.blank? || destination_flag != "true"
    @lane.lane_addnl_attrs.to_a.delete_if { |x| (delete_all_origin_attrs && x.for_origin?) || (delete_all_destination_attrs && x.for_destination?) }
  end

  def validate_lr(lr, error_lrs_count, params_manifest_id)
    Rails.logger.info "validate_lr multileg: #{lr.inspect}, #{params_manifest_id.inspect}"
    manifest = Manifest.find_by_id(params_manifest_id)
    Rails.logger.info "multileg Manifest: #{manifest.inspect}"
    lr_manifest_lane = manifest.try(:lane)
    Rails.logger.info "multileg lane: #{lr_manifest_lane.inspect}"
    if lr&.request_id.blank?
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
    params_manifest_id = @manifest&.id
    manifest = Manifest.find_by_id(params_manifest_id)
    lr_ids = params[:lr_ids].split(" ").compact
    Rails.logger.info "LR Ids for multileg: #{lr_ids}"
    return if lr_ids.blank?
    lrs = Lr.where("id IN (?)",lr_ids)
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
           error_lrs_count.push(lr&.number)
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
