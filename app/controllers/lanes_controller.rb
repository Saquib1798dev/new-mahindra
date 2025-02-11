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

class LanesController < DesktopController
  before_action :management_login_required, :except => [:set_distance, :lrs, :planner, :planner_content, :active_manifests, :consolidate_form,
                                                        :consolidate, :show, :procure_attached_vehicle, :create_trip_form, :create_trip, :attached_vehicles_count_list]
#  before_action :service_provider_login_required
  before_action :get_current_company
  before_action :get_service_provider
  before_action :set_second_level_menu_to_corporate_or_vendor, :except => [:lrs, :planner, :active_manifests, :procure_attached_vehicle]
  before_action :set_menu_to_bookings, :only => [:planner, :active_manifests, :procure_attached_vehicle]
  before_action :get_lane, :only => [:show, :audits, :set_distance, :stop_sequence, :rearrange_stop_sequence, :delete_stop_sequence, 
                                     :update_stop_sequence, :active_manifests, :schedule, :create_cluster_plans, :update_cluster_plans, 
                                     :attached_vehicles_count_list, :procure_attached_vehicle, :create_trip_form, :create_trip]
  before_action :get_my_lane, :only => [:edit, :update, :destory]
  before_action :get_filter_type, only: [:index]
  before_action :only => [:audits] {|l| l.authorize_filter([], true)} #allowing skip_check true for popups since no privilege req

  def index
      @lanes = @service_provider.lanes_for(@filter_type).paginate(page: params[:page], per_page: 15)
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
    @lane = @service_provider.lanes.build(:enroute_location_type => Lane::NO_ENROUTE_LOCATION)
    @lane.build_lane_services(@service_provider)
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
      flash[:notice] = "Successfully created lane."
      redirect_to service_provider_lane_path(@service_provider, @lane, view: 'lane')
    else
      render :action => 'new'
    end
  end

  def edit
    get_my_lane
    @lane.build_lane_services(@service_provider)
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

  def update
    params[:lane][:company_group_id] = nil if params[:single_shipper].present?
    params[:lane][:shipper_id] = nil if params[:company_group].present?
    get_my_lane
    if @lane.save_lane_and_update_lane_services(params[:lane])
      flash[:notice] = "Successfully updated lane."
      redirect_to service_provider_lane_path(@service_provider, @lane, view: 'lane')
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    get_my_lane
    get_lane_type(@lane)
    if @lane.can_deactivate_lane_for(@lane_type)
      @lane.deactivate_lane_attr
      flash[:notice] = "Successfully destroyed lane."
    else
      flash[:notice] = "Lane deletion failed as it associated with active manifest/consignment."
    end
    redirect_to service_provider_lanes_path(@service_provider)
  end

  def set_distance
    get_lane 
    d = params[:distance].to_f
    @lane.update_attribute(:map_distance, d)
  end

  def stop_sequence
    get_lane
    if @lane.enroute_location_type != Lane::SPECIFIC_ENROUTE_LOCATIONS ||
      @lane.static_route.blank? || @lane.static_route.stop_sequences.blank?
      flash[:error] = 'No enroute locations attached to this lane'
      redirect_to_referer_or_default(service_provider_lane_path(@service_provider, @lane))
    else
      @stop_sequences = @lane.static_route.sorted_stop_sequences
    end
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
    redirect_to stop_sequence_service_provider_lane_path(@service_provider, @lane)
  end

  def update_stop_sequence
    get_lane
    static_route_params =  params[:lane][:static_route_attributes]
    if @lane.static_route.update_attributes(static_route_params)
      flash[:notice] = "Successfully updated stops.";
    else
      flash[:error] = "Failed to update stops."
    end
    redirect_to service_provider_lane_path(@service_provider, @lane)
  end

  def lrs
    get_lane
    @lrs = @lane.all_eligible_lrs(current_user)
    @manifest = @lane.manifests.new()
  end

  def create_trip_form
    lr_ids  = (params[:lrs].to_h.map{|h| h[0] if h[1] == "on"}.compact if params[:lrs].present?)
    @vehicle = Vehicle.find_by_id(params[:vehicle_id].to_i)
    @at_or_av_vehicle = current_company.created_vehicle_availabilities.find_by_id(params[:available_vehicle_id]) if @vehicle.present? && params[:available_vehicle_id].present?
    @challan = current_company.challans.build(service_lane_id: @lane.id)
    @lrs = current_company.lrs.where(id: lr_ids).all if lr_ids.present?    
    @challan.assign_attributes({truck_category_id: @vehicle.try(:truck_category_id), vehicle_id: @vehicle.try(:id), service_provider_id: @at_or_av_vehicle.try(:service_provider_id),
                                driver1_id: @at_or_av_vehicle.try(:driver_id)}) if @at_or_av_vehicle.present?
    render_facebox_block
  end

  def create_trip
    @manifest = @lane.manifests.build(params[:manifest])
    if @manifest.save && @manifest.add_lrs_and_procure_from_planner(current_user, params[:lr_ids], params[:challan])
      flash[:notice] = create_safe_text_with_link("Successfully created Trip", @manifest.number, manifest_path(@manifest))
    else
      flash[:error] = "Unable to Create Trip"
    end
    redirect_to lrs_lane_path(@lane)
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
      query.group_by{|av| [av.truck_category_id, av.vehicle.truck_category.name]}.map{|k,v|  @count_list[k] = v.group_by(&:status)}
    end
    respond_to do |format|
      format.js
    end
  end

  def procure_attached_vehicle    
    @truck_category, @status = TruckCategory.find_by_id(params[:tc_id].to_i), params[:status]
    @vehicle_availabilities = current_company.created_vehicle_availabilities.where('status in (?)', params[:status]).
                           where('available_at_facility_id in (?) OR available_at_city in (?) OR available_at_state in (?)', current_user.facilities.map(&:id).uniq, current_user.subscribed_cities, current_user.subscribed_states).
                           joins(vehicle: :attached_vehicles).where("vehicles.truck_category_id = ? AND service_receiver_id = ? AND starts_at <= ? AND ends_at >= ?", params[:tc_id].to_i, current_company_id, Time.now, Time.now - 1.day)
    unless @lane.is_line_haul_lane
      @vehicle_availabilities = @vehicle_availabilities.where("attached_vehicles.facility_id in (?) ", current_user.facilities.map(&:id).uniq)
    end
    respond_to do |format|
      format.js
    end    
  end

  def planner
    @operation_type = params[:operation_type].presence || 'is_pickup_lane'
    @lanes = current_user.planner_lanes(@operation_type.to_sym)
  end

  def planner_content
    get_lane
    @data = @lane.fetch_planner_data(current_user)
    respond_to do |format|
      format.js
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
      redirect_to service_provider_lane_path(@service_provider, @lane, view: 'lane')
    else
      render :action => 'create_cluster_plans.html.erb'
    end
  end

  def active_manifests
    @manifests = @lane.active_manifests.paginate(page: 1)
    #render_facebox_block
    render 'manifests/index'
  end

  def schedule
    if request.put? && @lane.update_attributes(params[:lane])
      flash[:notice] = "Schedule saved"
      redirect_to service_provider_lane_path(@service_provider, @lane)
    else
      @origin_schedule = @lane.stop_schedules.detect { |s| s.stop_type == StopSchedule::ORIGIN }.presence ||
        @lane.stop_schedules.where(stop_type: StopSchedule::ORIGIN).presence ||
        @lane.stop_schedules.build(stop_type: StopSchedule::ORIGIN)

      @destination_schedule = @lane.stop_schedules.detect { |s| s.stop_type == StopSchedule::DESTINATION }.presence ||
        @lane.stop_schedules.where(stop_type: StopSchedule::DESTINATION).presence ||
        @lane.stop_schedules.build(stop_type: StopSchedule::DESTINATION)

      @stop_schedules = @lane.stop_sequences.order(:position).map { |stop_sequence|
        @lane.stop_schedules.detect { |s| s.stop_type == StopSchedule::STOP && s.stop_id == stop_sequence.id }.presence ||
        @lane.stop_schedules.where(stop_type: StopSchedule::STOP, stop_id: stop_sequence.id).presence ||
        @lane.stop_schedules.build(stop_type: StopSchedule::STOP, stop_id: stop_sequence.id)
      }
      render_facebox_block
    end
  end

  # def search
  #   @search_result = true
  #   @display_query = params[:q]
  #   #q  = params[:q]
  #   q  = params[:q].strip
  #   query = "(service_provider:#{current_company.id})"
  #   query = query +" AND (#{q})" if q.present?
  #   Rails.logger.debug("Generated Query: #{query}")
  #   search = ActsAsXapian::Search.new([Lane], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
  #   Rails.logger.debug("Search Results: #{search.results.inspect}")
  #   lanes = search.results.collect { |result| result[:model] }.compact
  #   @lanes = lanes.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
  #   render :action => 'index'
  # end


  # def search
  #   @search_result = true
  #   @display_query = params[:q].to_s.strip
  #   if @display_query.length > 1
  #     # Start by searching for lanes by service provider ID
  #     lanes = Lane.where("service_provider_id = ?", current_company.id)
  #     # Search the name column with a LIKE query for the given search term
  #     # Wildcards "%" allow for matching any part of the string, including special characters.
  #     lanes = lanes.where("name LIKE ?", "%#{@display_query}%")
  #     # Limit the results to the default page size
  #     lanes = lanes.limit(100)
  #     # If no results were found in the database query, fallback to search logic (if needed)
  #     if lanes.blank?
  #       lanes = Lane.none
  #     end
      
  #     # Paginate with the current page, defaulting to page 1 if not present
  #     @lanes = lanes.paginate(page: params[:page] || 1, per_page: 100)
  #   else
  #     # If query is too short, return an empty array
  #     @lanes = [].paginate(page: params[:page] || 1, per_page: 100)
  #   end
  
  #   render :action => 'index'
  # end

  def search
    @search_result = true
    @display_query = params[:q]
    q  = params[:q]
    query = "(service_provider:#{current_company.id})"
    query = query +" AND (#{q})" if q.present?
    search = ActsAsXapian::Search.new([Lane], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
    lanes = search.results.collect { |result| result[:model] }.compact
    @lanes = lanes.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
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
    redirect_to stop_sequence_service_provider_lane_path(@service_provider, @lane)
  end

  def get_lane_params(attrs)
    attrs[:company_group_id] = nil if params[:single_shipper].present?
    attrs[:shipper_id] = nil if params[:company_group].present?
    attrs[:origin_coordinatable_str] = attrs[:origin_coordinatable_str] == 'region' ? "Region|#{attrs[:origin_coordinatable_str_region]}" : attrs[:origin_coordinatable_str] == 'city' ? "City|#{get_city_id_by_state(attrs[:origin_coordinatable_str_city].split(','))}" : attrs[:origin_coordinatable_str_facility]
    attrs[:destination_coordinatable_str] = attrs[:destination_coordinatable_str] == 'region' ? "Region|#{attrs[:destination_coordinatable_str_region]}" : attrs[:destination_coordinatable_str] == 'city' ? "City|#{get_city_id_by_state(attrs[:destination_coordinatable_str_city].split(','))}" : attrs[:destination_coordinatable_str_facility]
    attrs.delete('origin_coordinatable_str_facility')
    attrs.delete('origin_coordinatable_str_city')
    attrs.delete('origin_coordinatable_str_region')
    attrs.delete('destination_coordinatable_str_region')
    attrs.delete('destination_coordinatable_str_facility')
    attrs.delete('destination_coordinatable_str_city')
    return attrs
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

  def can_destroy_lane?(lane_id)
    Manifest.where(lane_id: lane_id, status: 'active').blank? && TransportOrder.where(lane_id: lane_id).where('state NOT IN (?)', ['created', 'dispatched']).blank?
  end

  def fetch_appointment_slots
    company_ids = [@service_provider.id, params[:shipper_id], CompanyGroup.find_by_id(params[:company_group_id]).try(:companies).to_a.map(&:id)].flatten.uniq.select(&:present?)

    slots = AppointmentSlot.get_all_appointment_slots_only_for(company_ids)
    slots.present? ? (render json: slots) : (head :ok)
  end

  private

  def get_filter_type
    @filter_type = params[:filter_type].present? ? params[:filter_type] : Lane::DEFAULT_TYPE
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

  def get_lane_type(lane)
    @lane_type = case
             when lane.is_operation_lane
               Lane::OPERATION
             when lane.is_service_lane
               Lane::SERVICE
             else
               Lane::CONTRACT
             end
  end

  def get_my_lane
    get_lane
    if (@lane.blank? || !@lane.can_edit?(current_company)) then 
      flash[:error] = 'You donot have rights to modify this lane'
      redirect_to_referer_or_default(dashboard_path)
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
end
