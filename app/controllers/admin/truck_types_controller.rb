class Admin::TruckTypesController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_trucks
  def index
    @truck_types = TruckType.order('created_at DESC').paginate :page => params[:page]
  end
  
  def show
    @truck_type = TruckType.find(params[:id])
  end
  
  def new
    @truck_type = TruckType.new
  end
  
  def create
    @truck_type = TruckType.new(params[:truck_type])
    if @truck_type.save
      flash[:notice] = "Successfully created truck type."
      redirect_to admin_truck_type_path(@truck_type)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @truck_type = TruckType.find(params[:id])
  end
  
  def update
    @truck_type = TruckType.find(params[:id])
    if @truck_type.update_attributes(params[:truck_type])
      flash[:notice] = "Successfully updated truck_type."
      redirect_to admin_truck_type_path(@truck_type)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @truck_type = TruckType.find(params[:id])
    @truck_type.destroy
    flash[:notice] = "Successfully destroyed truck type."
    redirect_to admin_truck_types_url
  end

  private
  
  def set_second_level_menu_to_trucks
    @show_second_level_menu = true
    @selected_nav_link = 'admin/trucks'
  end
end
