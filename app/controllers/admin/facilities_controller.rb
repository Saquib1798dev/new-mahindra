class Admin::FacilitiesController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu

  # GET /admin/service_provider/:service_provider_id/facilities/new
  # GET /admin/shiper/:shipper_id/facilities/new
  def new
    @company =
      ServiceProvider.find_by_id(params[:service_provider_id]) || 
      Shipper.find_by_id(params[:shipper_id])
    @facility = @company.facilities.build

    respond_to do |format|
      format.html # new.html.erb
      format.xml  { render :xml => @facility }
    end
  end

  # GET /admin/service_provider/:service_provider_id/facilities/:id
  # GET /admin/shiper/:shipper_id/facilities/:id
  def show
    @facility = Facility.find(params[:id])
  end

  # GET /admin/service_provider/:service_provider_id/facilities/:id/edit
  # GET /admin/shiper/:shipper_id/facilities/:id/edit
  def edit
    @facility = Facility.find(params[:id])
  end

  def create
    @company = 
      ServiceProvider.find_by_id(params[:service_provider_id]) || 
      Shipper.find_by_id(params[:shipper_id])
    @facility = @company.facilities.build(params[:facility])

    respond_to do |format|
      if @facility.save
        format.html { redirect_to_company(@facility) }
      else
        format.html { render :action => 'new' }
        format.xml  { render :xml => @news.errors, :status => :unprocessable_entity }
      end
    end
  end

  def update
    @company = 
      ServiceProvider.find_by_id(params[:service_provider_id]) || 
      Shipper.find_by_id(params[:shipper_id])
    @facility = @company.facilities.find(params[:id])
    @facility.update_attributes(params[:facility])

    respond_to do |format|
      if @facility.errors.empty?
        format.html { redirect_to_company(@facility) }
        format.xml  { head :ok }
      else
        format.html { render :action => "edit" }
        format.xml  { render :xml => @facilities.errors, :status => :unprocessable_entity }
      end
    end
  end

  def destroy
    @company = 
      ServiceProvider.find_by_id(params[:service_provider_id]) || 
      Shipper.find_by_id(params[:shipper_id])
    @facility = @company.facilities.find(params[:id])

    # NOTE Safeguard; primary facility is tightly coupled with a company, can't
    # be deleted.
    if @facility.is_primary
      flash[:notice] = "Sorry, primary facility can not be deleted"
    else
      begin
        @facility.destroy
      rescue ShipxException => e
        flash[:error] = e.message
      end
    end

    respond_to do |format|
      format.html { redirect_to_company(@facility) }
      format.xml  { head :ok }
    end
  end

  protected

  def set_second_level_menu
    @show_second_level_menu = true
    if params[:service_provider_id].present?
      @selected_nav_link = 'admin/service_providers'
    elsif params[:shipper_id].present?
      @selected_nav_link = 'admin/shippers'
    end
  end

  def redirect_to_company(facility)
    facility.company.instance_of?(ServiceProvider) ? redirect_to(admin_service_provider_path(facility.company)) : redirect_to(admin_shipper_path(facility.company))
  end
end
