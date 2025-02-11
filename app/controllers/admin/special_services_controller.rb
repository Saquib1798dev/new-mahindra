class Admin::SpecialServicesController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_services

  def index
    @special_services = SpecialService.all
  end
  
  def show
    @special_service = SpecialService.find(params[:id])
  end
  
  def new
    @special_service = SpecialService.new
  end
  
  def create
    @special_service = SpecialService.new(params[:special_service])
    if @special_service.save
      flash[:notice] = "Successfully created special service."
      redirect_to admin_special_service_path(@special_service)
    else
      render :action => 'new'
    end
  end

  def edit
    @special_service = SpecialService.find_by_id(params[:id])
  end

  def update
    @special_service = SpecialService.find_by_id(params[:id])
    if @special_service.update_attributes(params[:special_service])
      flash[:notice] = "Successfully updated special service."
      redirect_to admin_special_service_path(@special_service)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @special_service = SpecialService.find_by_id(params[:id])
    @special_service.destroy
    flash[:notice] = "Successfully destroyed special service."
    redirect_to admin_special_services_url
  end

  def refresh_charge_types
    service = Service.find_by_id(params[:service_id])
    @special_service = SpecialService.find_by_id(params[:id]) if params[:id].present?
    @charge_types = service.present? ? charge_types_by(service) : []
  end

  private
  
  def set_second_level_menu_to_services
    @show_second_level_menu = true
    @selected_nav_link = 'admin/services'
  end

  def charge_types_by(service)
    return [] if service.blank?
    RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_SPECIAL)
  end
end
