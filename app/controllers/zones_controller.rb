# == Schema Information
#
# Table name: zones
#
#  id          :integer          not null, primary key
#  facility_id :integer
#  zone        :string(64)
#  creator_id  :integer
#  updater_id  :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#

class ZonesController < DesktopController
  before_action :management_or_manage_permission
  before_action :get_facility_and_partner
  before_action :set_second_level_menu_to_customers

  def index
    @zones = @facility.zones.sort_by(&:zone)
  end
  
  def new
    @zone = @facility.zones.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    @zone = @facility.zones.build(params[:zone])
    if @zone.save
      flash[:notice] = "Successfully created zone."
      redirect_to zones_path(:facility_id => @facility.id)
    else
      render :action => 'new'
    end
  end

  def destroy
    @zone = @facility.zones.find(params[:id])
    if @zone.destroy
      flash[:notice] = "Successfully deleted zone."
      redirect_to zones_path(:facility_id => @facility.id)
    else
      flash[:error] = @zone.errors.full_messages.join("\n")
      redirect_to zones_path(:facility_id => @facility.id)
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
