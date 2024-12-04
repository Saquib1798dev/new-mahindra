# == Schema Information
#
# Table name: putaway_preferences
#
#  id                  :integer          not null, primary key
#  facility_id         :integer
#  storage_category_id :integer
#  priority            :integer
#  zone                :string(64)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#

class PutawayPreferencesController < DesktopController
  before_action :get_facility_partner
  before_action :management_or_manage_permission
  before_action :set_second_level_menu_to_customers

  def new
    @putaway_preference = @facility.putaway_preferences.build
    respond_to do |format|
      format.html
      format.js{render_to_facebox}
    end
  end

  def index
    @putaway_preferences=@facility.putaway_preferences.sort_by(&:priority).paginate :page => params[:page], :per_page => 30
  end  


  def create
    @putaway_preference = @facility.putaway_preferences.build(params[:putaway_preference])
    if @putaway_preference.save
      flash[:notice] = "Successfully created putaway preference"
      redirect_to putaway_preferences_path(:facility_id => @facility.id)
    else
      render :action => 'new'
    end
  end  

  def edit
    @putaway_preference=@facility.putaway_preferences.find(params[:id])
    respond_to do |format|
      format.html
      format.js{render_to_facebox}
    end
  end  

  def destroy
    @putaway_preference = @facility.putaway_preferences.find(params[:id])
      if @putaway_preference.destroy
        flash[:notice] = "Successfully deleted putaway preference."
        redirect_to putaway_preferences_path(:facility_id => @facility.id)
      else
        flash[:error] = @putaway_preference.errors.full_messages.join("\n")
        redirect_to putaway_preferences_path(:facility_id => @facility.id)
      end
  end

  def update
    @putaway_preference = @facility.putaway_preferences.find(params[:id])
      if @putaway_preference.update_attributes(params[:putaway_preference])
        flash[:notice] = "Successfully updated putaway preference."
        redirect_to putaway_preferences_path(:facility_id => @facility.id)
      else
        render :action => 'edit'
      end
  end
  
  private
  def get_facility_partner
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

  def set_second_level_menu_to_customers
    @show_second_level_menu = true
    if @is_self
      @selected_nav_link = "facilities"
    else
      @selected_nav_link = "customers"
    end
  end
end
