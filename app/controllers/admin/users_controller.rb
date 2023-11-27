class Admin::UsersController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu

  # GET /admin/service_provider/:service_provider_id/users/new
  # GET /admin/shiper/:shipper_id/users/new
  def new
    @company = company_from_params()
    @user = @company.users.build
  end

  def show
    @company = company_from_params()
    @user = @company.users.find(params[:id])

    respond_to do |format|
      format.html # show.html.erb
    end
  end

  def edit
    @company = company_from_params()
    @user = @company.users.find(params[:id])
  end

  def create
    @company = company_from_params()
    @user = @company.users.build(params[:user])
    @user.is_management = true if params["user"]["is_management"] == "1"
    #@user.generate_login # not required; it's an entry in form.

    respond_to do |format|
      if @user.save
        flash[:generated_password] = "Account created. Temporary password for #{@user.login} is #{@user.password}"
        # Email should not be sent when a user is created by shipx_admin.
        #NotificationMailer.delay.shipper_activated(@user, @user.password)
        format.html { redirect_to_company(@user) }
      else
        format.html { render :action => "new" }
      end
    end
  end

  def update
    @company = company_from_params()
    @user = @company.users.find(params[:id])
    cache_key = "User-#{@user.id}-#{Digest::MD5.hexdigest(@user.user_privilege_symbols.to_s)}"
    User.cache_delete('generate_menu', cache_key)
    if params[:password] == 'reset'
      @user.generate_password
      if @user.save
        flash[:generated_password] = "New Password for #{@user.login} is #{@user.password}."
      else
        flash[:error] = @user.errors.full_messages.join(', ')
      end
    elsif params[:action_on_user] == 'disable'
      @user.disable_user!
    elsif params[:action_on_user] == 'enable'
      @user.enable_user!
    else
      @user.attributes = params[:user]
      @user.is_management = params["user"]["is_management"] == "1"? true : false
      @user.save
    end

    respond_to do |format|
      if @user.errors.empty?
        format.html { render :action => "show" }
      else
        format.html { render :action => "edit" }
      end
    end
  end

  def destroy
    @company = company_from_params()
    @user = @company.users.find(params[:id])
    @user.destroy

    respond_to do |format|
      format.html { redirect_to_company(@user) }
    end
  end

  def new_sp
   @user = User.new
  end

  # no auth required
  # POST /users/register
  def create_sp
    @user = User.new(params[:user])
    @user.is_management = true
    @user.facility.is_primary = true
    @user.facility.company.type = "ServiceProvider"

    if @user.save
      @user.reload
      @user.generate_login unless @user.login

      # NOTE Hack, shouldn't do this. Think a cleaner way.
      @user.facility.ensure_primary_user_on_facility

      redirect_to admin_service_providers_path
    else
      render :action => 'new_sp'
    end
  end

  private

  def set_menu_to_user
    @selected_menu = 'users'
  end

  def set_second_level_menu
    @show_second_level_menu = true
    if params[:action] == "new_sp"
      @selected_nav_link = 'admin/service_providers'
    elsif params[:service_provider_id].present?
      @selected_nav_link = 'admin/service_providers'
    elsif params[:shipper_id].present?
      @selected_nav_link = 'admin/shippers'
    end
  end

  def company_from_params
    ServiceProvider.find_by_id(params[:service_provider_id]) || Shipper.find_by_id(params[:shipper_id])
  end

  def redirect_to_company(user)
    user.employed_by.instance_of?(ServiceProvider) ? redirect_to(admin_service_provider_path(user.employed_by)) : redirect_to(admin_shipper_path(user.employed_by))
  end
end
