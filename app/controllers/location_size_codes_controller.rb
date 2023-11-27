# == Schema Information
#
# Table name: location_size_codes
#
#  id            :integer          not null, primary key
#  facility_id   :integer
#  name          :string(24)
#  description   :string(100)
#  length        :decimal(12, 3)
#  width         :decimal(12, 3)
#  height        :decimal(12, 3)
#  dimension_uom :string(10)
#  max_weight    :decimal(12, 3)
#  weight_uom    :string(10)
#  creator_id    :integer
#  updater_id    :integer
#  created_at    :datetime
#  updated_at    :datetime
#
# Indexes
#
#  index_location_size_codes_on_facility_id_and_name  (facility_id,name) UNIQUE
#

class LocationSizeCodesController < DesktopController
  before_filter :management_or_manage_permission
  before_filter :get_facility_and_partner
  before_filter :set_second_level_menu_to_customers

  def index
    @location_size_codes = @facility.location_size_codes.sort_by(&:name).paginate :page => params[:page], :per_page => 30
  end
  
  def new
    @location_size_code = @facility.location_size_codes.build( dimension_uom: @current_company.default_dimension_uom, weight_uom: @current_company.default_weight_measure)
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    @location_size_code = @facility.location_size_codes.build(params[:location_size_code])
    if @location_size_code.save
      flash[:notice] = "Successfully created location_size_code."
      redirect_to location_size_codes_path(:facility_id => @facility.id)
    else
      render :action => 'new'
    end
  end

  def edit
    @location_size_code = @facility.location_size_codes.find(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update
    @location_size_code = @facility.location_size_codes.find(params[:id])
    if @location_size_code.update_attributes(params[:location_size_code])
      flash[:notice] = "Successfully updated location_size_code."
      redirect_to location_size_codes_path(:facility_id => @facility.id)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @location_size_code = @facility.location_size_codes.find(params[:id])
    if @location_size_code.destroy
      flash[:notice] = "Successfully deleted location_size_code."
      redirect_to location_size_codes_path(:facility_id => @facility.id)
    else
      flash[:error] = @location_size_code.errors.full_messages.join("\n")
      redirect_to location_size_codes_path(:facility_id => @facility.id)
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
