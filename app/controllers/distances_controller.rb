class DistancesController < DesktopController
  # before_action :management_login_required
  before_action :get_facility_pair_and_partner
  before_action :management_or_manage_permission

  def index
    if params[:q].present?
      @facility_pair = @facility_pair.joins("INNER JOIN coordinates AS destination_coordinates ON destination_coordinates.id = coordinate_pairs.destination_coordinate_id INNER JOIN facilities ON facilities.id = destination_coordinates.coordinatable_id AND destination_coordinates.coordinatable_type = 'Facility' INNER JOIN companies ON companies.id = facilities.company_id AND destination_coordinates.coordinatable_type = 'Facility'").where("companies.name LIKE :search OR companies.code LIKE :search OR facilities.name LIKE :search OR facilities.city LIKE :search OR facilities.state LIKE :search", search: "%#{params[:q]}%")
    end
    @facility_pair = @facility_pair.paginate :page => params[:page], :per_page => 30
    @is_self       = @current_company_id == @facility.try(:company).try(:id)
  end
  
  def new
    @facility_pair = @facility_pair.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    params[:facility_pair][:origin_coordinate_id] = params[:facility_pair][:origin_coordinate_id].present? ? Facility.find(params[:facility_pair][:origin_coordinate_id]).coordinate.id : @facility_coordinate_id
    params[:facility_pair][:destination_coordinate_id] = params[:facility_pair][:destination_coordinate_id].present? ? Facility.find(params[:facility_pair][:destination_coordinate_id]).coordinate.id : @facility_coordinate_id
    @facility_pair = @facility_pair.build(params[:facility_pair])
    if @facility_pair.save
      origin_lat_long = @facility_pair.origin_coordinate.latlng
      desti_lat_long = @facility_pair.destination_coordinate.latlng
      if SidekiqWorker.is_worker_active?(UpdateGoogleDistanceWorker)
        Rails.logger.info("sidekiq ---UpdateGoogleDistanceWorker--- #{@facility_pair.id}")
        UpdateGoogleDistanceWorker.perform_async(current_company.id, origin_lat_long, desti_lat_long, @facility_pair.id)
      else
        Rails.logger.info("DJ ---UpdateGoogleDistanceWorker--- #{@facility_pair.id}")
        @facility_pair.send_later(:compute_and_save_google_distance, current_company, origin_lat_long, desti_lat_long)
      end
      flash[:notice] = "Successfully created distance."
      redirect_to distances_path(:facility_id => @facility.id)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @facility_pair = @facility_pair.find(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def update
    @facility_pair = @facility_pair.find(params[:id])
    if @facility_pair.update_attributes(params[:facility_pair])
      flash[:notice] = "Successfully updated distance."
      redirect_to distances_path(:facility_id => @facility.id)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @facility_pair = @facility_pair.find(params[:id])
    @facility_pair.destroy
    flash[:notice] = "Successfully deleted distance."
    redirect_to distances_path(:facility_id => @facility.id)
  end

  private

  def get_facility_pair_and_partner
    @facility_coordinate_id = Facility.find(params[:facility_id]).coordinate.try(:id)
    @facility_pair = FacilityPair.where("origin_coordinate_id = ? or destination_coordinate_id = ?", @facility_coordinate_id, @facility_coordinate_id)
    @facility = Facility.find_by_id(params[:facility_id])
    if @facility.present? && (current_company.primary_customer?(@facility.company_id) ||
                               current_company.secondary_customer?(@facility.company) || current_company_id == @facility.company_id || current_company.hub_companies.include?(@facility.company))
      @show_second_level_menu = true
      @partner = @facility.company
      @selected_nav_link = "customers"
    else
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(partners_path(:partner => CUSTOMER, :type => PRIMARY))
    end
  end
end
