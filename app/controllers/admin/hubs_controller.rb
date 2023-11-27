class Admin::HubsController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_hubs

  def index
    @hubs = Hub.order('created_at DESC').paginate :page => params[:page]
  end
  
  def show
    @hub = Hub.find(params[:id])
  end
  
  def new
    @hub = Hub.new
    @hub.build_coordinate
  end
  
  def create
    @hub = Hub.new(params[:hub])
    if @hub.save
      flash[:notice] = "Successfully created hub."
      redirect_to admin_hub_path(@hub)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @hub = Hub.find(params[:id])
  end
  
  def update
    @hub = Hub.find(params[:id])
    if @hub.update_attributes(params[:hub])
      flash[:notice] = "Successfully updated hub."
      redirect_to admin_hub_path(@hub)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @hub = Hub.find(params[:id])
    @hub.destroy
    flash[:notice] = "Successfully destroyed hub."
    redirect_to admin_hubs_url
  end

  private
  
  def set_second_level_menu_to_hubs
    @show_second_level_menu = true
    @selected_nav_link = 'admin/hubs'
  end
end
