class Partners::FacilitiesController < Partners::RelationshipsController
  before_action :management_or_manage_permission
  before_action :set_partner
  before_action :set_facility, :only => [:edit, :ajax_edit, :show, :update, :destroy, :get_all_events]

  #filter_access_to :all, :model => 'Facility'

  def show
    redirect_to :action => "edit", :partner => @partner_type
  end

  def edit
    @audits = @facility&.viewable_audits
  end

  def ajax_edit
    # for editing one's own facility from responses#show
    @partner = @current_company if @partner.blank? && params[:partner_id].to_i == @current_company.id
    @consumer_company = consumer_company
    render_facebox_block
  end

  def update
    current_user.subscribed_customer_facilities_clear_cache
    params[:facility]["is_ship_to_address"] = false unless params[:facility]["is_ship_to_address"].present?
    params[:facility]["is_ship_from_address"] = false unless params[:facility]["is_ship_from_address"].present?
    respond_to do |format|
      if @facility.update_attributes(params[:facility])
        format.html do 
          flash[:notice] = "Facility updated"
          redirect_to edit_partner_facility_path(:partner => @partner_type)
        end
        format.js
      else
        @audits = @facility.viewable_audits
        format.html {render :action=>"edit", :partner => @partner_type }
        format.js {render_to_facebox :template => "/partners/facilities/ajax_edit", :msg => @facility.errors, :partner => @partner_type }
      end
    end
  end

  def new
    @facility = @partner.facilities.build
    @primary_user = @facility.users.build
  end

  # GET /facilities/:id/get_all_events
  def get_all_events
    @events = @facility.events
    respond_to do |format|
      format.js
    end
  end

  def create
    current_user.subscribed_customer_facilities_clear_cache
    in_hash = params[:facility].to_h.dup.with_indifferent_access
    user_attributes =  in_hash.delete('users_attributes').to_a.first.last
    in_hash[:facility_users_attributes] = {"0" => { :user_attributes => user_attributes}}
    in_hash = {:facilities_attributes => {"0" => in_hash}}

    status, error, facility, user = current_company.add_facility_user_and_relationship(in_hash, @partner, @partner_type, from_api=false)
    #@facility = @partner.facilities.new params[:facility]
    # raise Exception.new("facility not attached to shipper") unless @facility.company_id == @partner.id
    if status
      flash[:error] = nil
      redirect_to partner_path(@partner, :partner => @partner_type)
    else
      @facility = @partner.facilities.new(params[:facility])
      @primary_user = @facility.users.first
      error_message = error.present? ? error : "Facility could not be created, please enter all the mandatory fields"
      flash[:error] = error_message
      # @primary_user = @facility.users[0]
      # @primary_user.id =nil
      render :action=>"new", :partner => @partner_type
    end
  end

  def destroy
    current_user.subscribed_customer_facilities_clear_cache
    #If facility was created by my company and it is not my primary facility, then I can delete it.
    if (User.find_by_id(@facility.creator_id).try(:employed_by).try(:id) == current_user.employed_by.id ) then
      unless (current_user.primary_facility.id  == @facility.id) then
        begin
          @facility.destroy
        rescue ShipxException => e
          flash[:error] = e.message
        end
      else 
        flash[:notice] = "Primary facility cannot be deleted"
      end
    else
      flash[:notice] = "Facility is not created by #{current_user.employed_by.try(:name)}"
    end
    redirect_to edit_partner_path(@partner, :partner => @partner_type)
  end
  
  protected 
  def set_facility
    @facility = Facility.where(:id => params[:id]).includes(:users).first unless params[:id].blank?
  end

end
