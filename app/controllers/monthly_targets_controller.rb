class MonthlyTargetsController < DesktopController
  # before_filter :management_login_required
  before_filter :get_facility_and_partner
  before_filter :set_second_level_menu_to_customers
  before_filter :management_or_manage_permission

  def index
    @monthly_targets = @facility.monthly_targets.sort_by {|t| [t.year, t.month] }.paginate :page => params[:page], :per_page => 30
  end
  
  def new
    today = Date.current
    @monthly_target = @facility.monthly_targets.build(:year => today.year, :month => today.month)
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    @monthly_target = @facility.monthly_targets.build(params[:target])
    if @monthly_target.save
      flash[:notice] = "Successfully created target."
      redirect_to monthly_targets_path(:facility_id => @facility.id)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @monthly_target = @facility.monthly_targets.find(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def update
    @monthly_target = @facility.monthly_targets.find(params[:id])
    if @monthly_target.update_attributes(params[:target])
      flash[:notice] = "Successfully updated target."
      redirect_to monthly_targets_path(:facility_id => @facility.id)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @monthly_target = @facility.monthly_targets.find(params[:id])
    @monthly_target.destroy
    flash[:notice] = "Successfully deleted target."
    redirect_to monthly_targets_path(:facility_id => @facility.id)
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
