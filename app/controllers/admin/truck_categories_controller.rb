class Admin::TruckCategoriesController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_trucks

  def index
    if params[:search]
      @truck_categories = TruckCategory.search(params[:search]).paginate :page => params[:page], :per_page => 15
    else
      @truck_categories = TruckCategory.order('created_at DESC').all.paginate :page => params[:page]
    end
  end
  
  def list
    @truck_categories = TruckCategory.order('created_at DESC').all.paginate :page => params[:page]
    @truck_types      = TruckType.all
    @truck_size       = TruckSize.all
  end

  def show
    @truck_category = TruckCategory.find(params[:id])
  end
  
  def new
    @truck_category = TruckCategory.new
  end
  
  def create
    @truck_category = TruckCategory.new(params[:truck_category])
    if @truck_category.save
      flash[:notice] = "Successfully created truck category."
      redirect_to admin_truck_category_path(@truck_category)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @truck_category = TruckCategory.find(params[:id])
  end
  
  def update
    @truck_category = TruckCategory.find(params[:id])
    if @truck_category.update_attributes(params[:truck_category])
      flash[:notice] = "Successfully updated truck category."
      redirect_to admin_truck_category_path(@truck_category)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @truck_category = TruckCategory.find(params[:id])
    @truck_category.destroy
    flash[:notice] = "Successfully destroyed truck category."
    redirect_to admin_truck_categories_url
  end

  private
  
  def set_second_level_menu_to_trucks
    @show_second_level_menu = true
    @selected_nav_link = 'admin/trucks'
  end
end
