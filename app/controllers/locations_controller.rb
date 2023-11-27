# == Schema Information
#
# Table name: locations
#
#  id               :integer          not null, primary key
#  facility_id      :integer
#  name             :string(255)
#  created_at       :datetime
#  updated_at       :datetime
#  is_shipping_dock :boolean          default(FALSE)
#  size_code        :string(24)
#  zone             :string(64)
#

class LocationsController < DesktopController
  before_filter :management_or_manage_permission
  before_filter :get_facility_and_partner
  before_filter :set_second_level_menu_to_customers

  def index
    @locations = @facility.locations.sort_by(&:name).paginate :page => params[:page], :per_page => 30
  end
  
  def new
    @location = @facility.locations.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    @location = @facility.locations.build(params[:location])
    if @location.save
      flash[:notice] = "Successfully created location."
      redirect_to locations_path(:facility_id => @facility.id, is_dock: params[:is_dock])
    else
      render :action => 'new', is_dock: params[:is_dock]
    end
  end

  def edit
    @location = @facility.locations.find(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update
    @location = @facility.locations.find(params[:id])
    if @location.update_attributes(params[:location])
      flash[:notice] = "Successfully updated location."
      redirect_to locations_path(:facility_id => @facility.id)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @location = @facility.locations.find(params[:id])
    if @location.destroy
      flash[:notice] = "Successfully deleted location."
      redirect_to locations_path(:facility_id => @facility.id)
    else
      flash[:error] = @location.errors.full_messages.join("\n")
      redirect_to locations_path(:facility_id => @facility.id)
    end
  end

  private

  def set_second_level_menu_to_customers
    @show_second_level_menu = true
    if @is_self
      @selected_nav_link = "facilities"
    else
      @selected_nav_link = "customers"
    end
  end

  def get_facility_and_partner
    @facility = Facility.find_by_id(params[:facility_id])
    if @facility.present? && (current_company.id == @facility.company_id || current_company.primary_customer?(@facility.company_id))
      if current_company.id == @facility.company_id 
        @is_self = true
      else
        @partner = @facility.company
        @is_self = false
      end
    else
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(partners_path(:partner => CUSTOMER, :type => PRIMARY))
    end
  end
end
