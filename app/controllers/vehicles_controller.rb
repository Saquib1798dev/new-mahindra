# == Schema Information
#
# Table name: vehicles
#
#  id                         :integer          not null, primary key
#  registration_number        :string(20)
#  owners_name                :string(100)
#  permit_number              :string(50)
#  chasis_number              :string(50)
#  insurance_number           :string(50)
#  insurancecopy_file_name    :string(255)
#  insurancecopy_content_type :string(255)
#  insurancecopy_file_size    :integer
#  rcbookcopy_file_name       :string(255)
#  rcbookcopy_content_type    :string(255)
#  rcbookcopy_file_size       :integer
#  vehicle_category           :string(255)
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  insurance_with             :string(60)
#  engine_number              :string(25)
#  truck_category_id          :integer
#  manufacturer_name          :string(255)
#  manufactured_on            :string(255)
#  manufacturer_model         :string(255)
#  np_available               :boolean
#  permit_expiring_at         :datetime
#  fc_status                  :string(255)
#  is_blacklisted             :boolean
#  blacklist_reason_code      :string(255)
#  notes                      :text
#  gps_device_id              :integer
#
# Indexes
#
#  index_vehicles_on_id                   (id)
#  index_vehicles_on_registration_number  (registration_number)
#

class VehiclesController < DesktopController
  before_action :service_provider_login_required
  before_action :set_menu_to_vehicles
  # filter_access_to :all

  def index
    if params[:type] == "controlled" 
      #@vehicles = current_company.managed_vehicles.paginate(page: params[:page], per_page: 30)
      @vehicles = Vehicle.joins(:subscribed_vehicles => :company).where("subscribed_vehicles.company_id = ?",current_company.id).where("managed_by_company_id = ? or owned_by_company_id = ?", current_company.id, current_company.id).paginate(page: params[:page], per_page: 30)
      @_type = "controlled"
    else
      #@vehicles = current_company.vehicles(params[:page])
      @vehicles = Vehicle.joins(:subscribed_vehicles => :company).where("subscribed_vehicles.company_id = ?",current_company.id).paginate(page: params[:page], per_page: 30)
      #Vehicle.order("created_at DESC").paginate(page: params[:page], per_page: 30)
      @_type = "subscribed"
    end
  end

  def show
    if params[:type] == "controlled" 
      @_type = "controlled"
    else
      @_type = "subscribed"
    end
    @vehicle = current_company.find_vehicle(params[:id])
    unless @vehicle.present?
      flash[:error] = 'Vehicle Not Found'
      redirect_to vehicles_path
      return
    end
    @supplementary_service_orders = @vehicle.supplementary_service_orders if @vehicle.present?
    @subscribed_vehicle = @vehicle.try(:subscribed_vehicle_for, current_company)
    @attachments = @subscribed_vehicle.all_attachments

    @clrh = CheckListResponseHeader.fetch_active("SubscribedVehicle",@subscribed_vehicle.id).last
    @list_details = @clrh.check_list_response_details.where(status:true) if @clrh.present?

    render_facebox_block
  end

  def new
    @vehicle = Vehicle.new
  end

  def edit
    @vehicle = current_company.find_vehicle(params[:id])
  end

  def create
    @vehicle = Vehicle.new(params[:vehicle])
    @vehicle.company_id = current_company.id

    if @vehicle.create_with_subscription
      flash[:success] = 'Vehicle record added'
      redirect_to vehicles_path
    else
      render :action => "new"
    end
  end

  def update
    @vehicle = Vehicle.find(params[:id])

    begin
      if @vehicle.update_attributes(params[:vehicle])
        flash[:success] = 'Vehicle record updated'
        redirect_to vehicles_path
      else
        render :action => "edit"
      end
    rescue => e
      flash[:error] = "#{e.to_s}"
      render :action => "edit"
    end
  end

  def destroy
    @vehicle = current_company.find_vehicle(params[:id])
    if @vehicle.present? && current_company.delete_vehicle(@vehicle)
      flash[:notice] = "Vehicle record deleted"
    else
      flash[:notice] = "Vehicle could not be deleted"
    end
    if params[:type].present? 
      redirect_to vehicles_path(:type => params[:type]) 
    else
      redirect_to(vehicles_path)
    end
  end

  def details
    @vehicle = current_company.find_vehicle(params[:id])
    #below code for if vehicle not found
    unless @vehicle.present?
      flash[:notice] = 'Vehicle Not Found'
      redirect_to(vehicles_path)
      return
    end

    vehciles_company_id = @vehicle.managed_by_company_id || @vehicle.owned_by_company_id
    if current_company.id ==  vehciles_company_id
      @_type = "controlled"
    else
      @_type = "subscribed"
    end

    @supplementary_service_orders = @vehicle.supplementary_service_orders if @vehicle.present?
    @subscribed_vehicle = @vehicle.try(:subscribed_vehicle_for, current_company)
    @attachments = @subscribed_vehicle.all_attachments
    @clrh = CheckListResponseHeader.fetch_active("SubscribedVehicle",@subscribed_vehicle.id).last
    @list_details = @clrh.check_list_response_details.where(status:true) if @clrh.present?
    render_facebox_block
  end

  def get_all_events
    @vehicle = current_company.find_vehicle(params[:id])
    @events = @vehicle.events
    respond_to do |format|
      format.js
    end
  end

  def search
    if params[:type] == "controlled" 
      @_type = "controlled"
    else
      @_type = "subscribed"
    end
    @search_result = true
    @display_query = params[:q].to_s
    @referer = params[:referer]
    if @display_query.length > 3
      @vehicles = Vehicle.eager_load(:subscribed_vehicles).
                          where("subscribed_vehicles.company_id = ? ", current_company.id).
                          where("registration_number like ?", "%#{Vehicle.sanitize(@display_query)}%")
      @vehicles = @vehicles.where("managed_by_company_id = ? or owned_by_company_id = ?", current_company.id, current_company.id) if params[:type] == "controlled"
      @vehicles = @vehicles.paginate(page: 1, per_page: DEFAULT_SEARCH_PAGE_SIZE)
      if @vehicles.blank?
        query_str = "#{current_company.name} (#{@display_query})"
        search = ActsAsXapian::Search.new([Vehicle], query_str, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
        vehicle_ids = search.results.collect { |result| result[:model] }.compact.uniq.map(&:id)
        @vehicles = Vehicle.where(id: vehicle_ids).eager_load(:subscribed_vehicles).where("subscribed_vehicles.company_id = ? ", current_company.id)
        @vehicles = @vehicles.select { |v| [v.managed_by_company_id, v.owned_by_company_id].include?(current_company.id) } if params[:type] == "controlled"
      end
    else
      @vehicles = []
    end
    render :action => 'index'
  end
end
