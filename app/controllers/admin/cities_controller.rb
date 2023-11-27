class Admin::CitiesController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_cities
  def index
    @cities = City.order(:name).paginate :per_page => 102, :page => params[:page]
  end

  def search
    if params[:q].present?
      cities = City.where("name LIKE ?", "#{params[:q]}%").limit(DEFAULT_SEARCH_PAGE_SIZE)
    end
    @cities = (cities.present? ? cities.flatten.compact : []).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    render :action => 'index'
  end

  def home
  end


  def show
    @city = City.find(params[:id])
  end
  
  def new
    @city = City.new
  end
  
  def create
    @city = City.new(params[:city])
    if @city.save
      flash[:notice] = "Successfully created city."
      redirect_to admin_city_path(@city)
    else
      render :action => 'new'
    end
  end

  def add_alias
    ali = CityAlias.new(params[:city_alias])
    if ali.save
      flash[:notice] = "Successfully created alias."
      redirect_to city_aliases_admin_cities_path
    else
      msgs = ali.errors.full_messages.to_sentence if ali.errors.messages.present?
      flash[:error] = msgs
      @alias = CityAlias.new(params[:city_alias])
      render :action => 'new_alias'
    end
  end

  def update_alias
      @alias = CityAlias.find(params[:id])
      if @alias.update_attributes(params[:city_alias])
        flash[:notice] = "Successfully Updated the alias."
      redirect_to city_aliases_admin_cities_path
      else
        render :action => 'edit_alias'
      end
  end

  def edit_alias
    @alias = CityAlias.find(params[:id])
    respond_to do |format|
      format.js { render_to_facebox }
    end
  end

  def delete_alias
    @alias = CityAlias.find(params[:id]).destroy
    flash[:notice] = "Successfully Deleted the alias."
      redirect_to city_aliases_admin_cities_path
  end

  def city_aliases
    @aliases = CityAlias.all
  end

  def new_alias
    @alias = CityAlias.new
    respond_to do |format|
      format.js { render_to_facebox }
    end
  end
  
  def edit
    @city = City.find(params[:id])
  end
  
  def update
    @city = City.find(params[:id])
    if @city.update_attributes(params[:city])
      flash[:notice] = "Successfully updated city."
      redirect_to admin_city_path(@city)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @city = City.find(params[:id])
    if @city.destroy
      flash[:notice] = "Successfully destroyed city."
    else
      flash[:error] = @city.errors.present? ? @city.errors.full_messages.join(",") : "City in use, cannot be deleted"
    end
    redirect_to admin_cities_url
  end

  private
  
  def set_second_level_menu_to_cities
    @show_second_level_menu = true
    @selected_nav_link = 'admin/cities'
  end
end
