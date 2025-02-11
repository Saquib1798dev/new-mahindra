class SchedulesController < DesktopController
  # before_action :management_login_required
  before_action :get_facility_and_partner
  before_action :set_second_level_menu_to_customers
  before_action :management_or_manage_permission

  def index
    @schedules = @facility.pickup_schedules.paginate :page => params[:page], :per_page => 30
  end
  
  def new
    @schedule = @facility.pickup_schedules.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    @schedule = @facility.pickup_schedules.build(params[:trip_schedule])
    if @schedule.save
      flash[:notice] = "Successfully created schedule."
      redirect_to schedules_path(:facility_id => @facility.id)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @schedule = @facility.pickup_schedules.find(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def update
    @schedule = @facility.pickup_schedules.find(params[:id])
    if @schedule.update_attributes(params[:trip_schedule])
      flash[:notice] = "Successfully updated schedule."
      redirect_to schedules_path(:facility_id => @facility.id)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @schedule = @facility.pickup_schedules.find(params[:id])
    @schedule.destroy
    flash[:notice] = "Successfully deleted schedule."
    redirect_to schedules_path(:facility => @facility.id)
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
    if @facility.present? && (current_company.primary_customer?(@facility.company_id) || current_company.id == @facility.company_id)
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
