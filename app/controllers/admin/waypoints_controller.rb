class Admin::WaypointsController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_waypoints
  before_action :get_waypoint, only: [:edit, :show, :update, :destroy]
  def index
    @waypoints = Waypoint.order(:name).paginate :per_page => 102, :page => params[:page]
  end

  def show
  end

  def show_mapping
    @city_pair = CityPair.find(params[:id])
  end

  def add_city_pair
    @city_pair = CityPair.new
  end

  def create_city_pair
    @city_pair = CityPair.new(params[:city_pair].merge({:service_provider_id => current_company.id}))
    if @city_pair.save
      flash[:success] = "Succesfully created mapping."
      redirect_to action: :show_mapping, id: @city_pair.id
    else
      flash.now[:error] = "Unable to create city pair mapping"
      render :action => 'add_city_pair'
    end
  end

  def delete_city_pair
    @city_pair = CityPair.find(params[:id])
    @city_pair.destroy
    redirect_to mapping_admin_waypoints_path
  end

  def new
    @waypoint = Waypoint.new
  end

  def create
    @waypoint = Waypoint.new(params[:waypoint])
    if @waypoint.save
      flash[:notice] = "Successfully created waypoint."
      redirect_to admin_waypoint_path(@waypoint)
    else
      render :action => 'new'
    end
  end

  def edit
  end

  def update
    if @waypoint.update_attributes(params[:waypoint])
      flash[:notice] = "Successfully updated waypoint."
      redirect_to admin_waypoint_path(@waypoint)
    else
      render :action => 'edit'
    end
  end

  def destroy
    if WaypointMapping.where(waypoint_id: @waypoint.id).present?
      flash[:error] = "Waypoint is configured on a city pair"
      redirect_to admin_waypoints_url
    elsif @waypoint.destroy
      flash[:notice] = "Successfully destroyed waypoint."
      redirect_to admin_waypoints_url
    else
      flash[:error] = "Could not delete waypoint"
      redirect_to admin_waypoints_url
    end
  end

  def refresh_mapping
    @city_pair = get_city_pair(params, create_new = true)
    respond_to do |format|
      format.js
    end
  end

  def mapping
    @city_pairs = CityPair.paginate(:page => params[:page], :per_page => 20)
    @city_pair = get_city_pair(params, create_new = true)
  end

  def rearrange_mapping
    @city_pair = get_city_pair(params)
    if @city_pair.present?
      waypoint_mappings = @city_pair.waypoint_mappings
      waypoint_mappings.each do |wpm|
        if sequence == params[:waypoint_mapping_table].index(wpm.id.to_s)
          wpm.update_attribute(:sequence, sequence) unless wpm.sequence == sequence
        end
      end
    end
    render :nothing => true, :status => 200
  end

  def update_mapping
    @city_pair = get_city_pair(params)
    if @city_pair.present? && @city_pair.update_attributes(params[:city_pair])
      flash[:notice] = 'Update successful'
      redirect_to action: :show_mapping, id: @city_pair.id
    else
      flash[:error] = @city_pair.errors.full_messages.join(",").presence || 'Update failed'
      redirect_to action: :show_mapping, id: @city_pair.id
    end
  end

  def add_mapping
    @city_pair = get_city_pair(params, create_new: true)
    @city_pair.save! if @city_pair.new_record?
  end

  def create_mapping
    @city_pair = get_city_pair(params)
    waypoint = get_new_waypoint(@city_pair, params)
    if waypoint.present? && waypoint.save
      Rails.logger.info("City Pair #{@city_pair.name} - Waypoint: #{waypoint.display_name} created at @ #{Time.zone.now}")
      flash[:notice] = "Successfully added waypoint"
      redirect_to action: :show_mapping, id: @city_pair.id
    else
      flash[:error] = waypoint.presence && waypoint.errors.full_messages.join(",") || "Could not add waypoint"
      render 'add_mapping'
    end
  end

  def delete_mapping
    @city_pair = CityPair.find(params[:city_pair_id]) if params[:city_pair_id].present?
    if @city_pair.present?
      wpm = @city_pair.waypoint_mappings.find(params[:waypoint_mapping_id])
      if wpm.present? && wpm.destroy
        Rails.logger.info("City Pair #{@city_pair.name} - Waypoint: #{wpm.display_name} deleted @ #{Time.zone.now}")
        flash[:notice] = 'Update successful'
        redirect_to action: :show_mapping, id: @city_pair.id
      else
        flash[:error] = 'Update failed'
        redirect_to action: :show_mapping, id: @city_pair.id
      end
    else
      flash[:error] = 'Update failed'
      redirect_to mapping_admin_waypoints_path
    end
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    search = ActsAsXapian::Search.new([CityPair], params[:q], :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
    @city_pairs = search.results.collect { |result| result[:model] }.compact
    render :action => 'search_results'
  end

  def search_results
  end

  private

  def set_second_level_menu_to_waypoints
    @show_second_level_menu = true
    @selected_nav_link = 'admin/waypoints'
  end

  def get_waypoint
    @waypoint = Waypoint.find(params[:id])
  end

  def get_city_pair(params, create_new = false)
    get_city_pair_by_id(params[:city_pair_id]).presence ||
      get_city_pair_by_city_ids(params[:origin_city_id], params[:destination_city_id], create_new)
  end

  def get_city_pair_by_id(city_pair_id)
    city_pair = city_pair_id.presence && CityPair.find_by_id(city_pair_id)
    @origin_city_id = city_pair.try(:origin_city_id)
    @destination_city_id = city_pair.try(:destination_city_id)
    city_pair
  end

  def get_city_pair_by_city_ids(orig_city_id, dest_city_id, create_new = false)
    orig_city = City.find(orig_city_id) if orig_city_id.present?
    dest_city = City.find(dest_city_id) if dest_city_id.present?
    orig_city.try(:set_coordinate)
    dest_city.try(:set_coordinate)
    @origin_city_id = orig_city.try(:id)
    @destination_city_id = dest_city.try(:id)
    orig_coord_id = orig_city.try(:coordinate).try(:id)
    dest_coord_id = dest_city.try(:coordinate).try(:id)
    CityPair.where(service_provider_id: current_company_id, origin_coordinate_id: orig_coord_id, destination_coordinate_id: dest_coord_id).first.presence ||
      (create_new && CityPair.new(service_provider_id: current_company_id, origin_coordinate_id: orig_coord_id, destination_coordinate_id: dest_coord_id))
  end

  def get_new_waypoint(city_pair, params)
    return false if city_pair.blank? || params[:city_pair].blank? || params[:city_pair][:waypoint_mapping].blank?
    waypoint_mapping = city_pair.waypoint_mappings.build(params[:city_pair][:waypoint_mapping])
    waypoint_mapping.sequence = city_pair.waypoint_mappings.select(:sequence).map(&:sequence).compact.max.to_i + 1
    waypoint_mapping
  end
end
