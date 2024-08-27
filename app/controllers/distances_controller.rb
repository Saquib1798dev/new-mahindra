class DistancesController < DesktopController
  # before_filter :management_login_required
  before_filter :get_facility_pair_and_partner
  before_filter :management_or_manage_permission

  def index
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
