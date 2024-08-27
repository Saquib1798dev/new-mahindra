class Admin::TruckSizesController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_trucks
  def index
    @truck_sizes = TruckSize.order('created_at DESC').paginate :page => params[:page]
  end
  
  def show
    @truck_size = TruckSize.find(params[:id])
  end
  
  def new
    @truck_size = TruckSize.new
  end
  
  def create
    @truck_size = TruckSize.new(params[:truck_size])
    if @truck_size.save
      flash[:notice] = "Successfully created truck size."
      redirect_to admin_truck_size_path(@truck_size)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @truck_size = TruckSize.find(params[:id])
  end
  
  def update
    @truck_size = TruckSize.find(params[:id])
    if @truck_size.update_attributes(params[:truck_size])
      flash[:notice] = "Successfully updated truck_size."
      redirect_to admin_truck_size_path(@truck_size)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @truck_size = TruckSize.find(params[:id])
    @truck_size.destroy
    flash[:notice] = "Successfully destroyed truck size."
    redirect_to admin_truck_sizes_url
  end

  private
  
  def set_second_level_menu_to_trucks
    @show_second_level_menu = true
    @selected_nav_link = 'admin/trucks'
  end
end
