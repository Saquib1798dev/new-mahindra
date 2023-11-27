class Admin::StaffsController < DesktopController
  before_filter :admin_management_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_staffs

  def index
    @staffs = Company.transtech.users.order('created_at DESC').paginate :page => params[:page]

    respond_to do |format|
      format.html # index.html.erb
      format.xml  { render :xml => @staffs }
    end
  end

  def show
    @staff = Company.transtech.users.find(params[:id])

    respond_to do |format|
      format.html # show.html.erb
      format.xml  { render :xml => @staff }
    end
  end

  def new
    @staff = Company.transtech.primary_facility.users.build

    respond_to do |format|
      format.html # new.html.erb
      format.xml  { render :xml => @staff }
    end
  end

  def edit
    @staff = Company.transtech.users.find(params[:id])
  end

  def create
    @staff = Company.transtech.users.build(params[:staff])
    @staff.facility_id = Company.transtech.primary_facility_id
    @staff.is_management = true if params["staff"]["is_management"] == "1"

    respond_to do |format|
      if @staff.save
        flash[:success] = 'Hub Organization staff was successfully created.'
        format.html { redirect_to admin_staffs_path }
        format.xml  { render :xml => @staff, :status => :created, :location => @staff }
      else
        format.html { render :action => "new" }
        format.xml  { render :xml => @staff.errors, :status => :unprocessable_entity }
      end
    end
  end

  def update
    @staff = Company.transtech.users.find(params[:id])
    if params[:password] == 'reset'
      @staff.generate_password
      if @staff.save
        flash[:generated_password] = "New Password for #{@staff.login} is #{@staff.password}."
      else
        flash[:error] = @staff.errors.full_messages.join(', ')
      end
    elsif params[:action_on_user] == 'disable'
      @staff.disable_user!
    elsif params[:action_on_user] == 'enable'
      @staff.enable_user!
    else
      @staff.update_attributes(params[:staff])
      #@staff.update_attribute(:is_management, params["staff"]["is_management"] == "1"? true : false)
    end

    respond_to do |format|
      if @staff.errors
        flash[:succcess] = 'Hub Organization staff was successfully updated.'
        format.html { render :action => "show" }
        format.xml  { head :ok }
      else
        format.html { render :action => "edit" }
        format.xml  { render :xml => @staff.errors, :status => :unprocessable_entity }
      end
    end
  end

  def destroy
    @staff = Company.transtech.users.find(params[:id])
    @staff.destroy

    respond_to do |format|
      format.html { redirect_to admin_staffs_path }
      format.xml  { head :ok }
    end
  end

  private

  def set_second_level_menu_to_staffs
    @show_second_level_menu = true
    @selected_nav_link = 'admin/staffs'
  end
end
