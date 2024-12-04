class Admin::CompanyPrivilegesController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings

  def index
    @company_privileges = CompanyPrivilege.all
  end

  def show
    @company_privilege = CompanyPrivilege.find(params[:id])
    @privileges = CategoryCode.where(:category => 'PrivilegeClassification').map(&:name).compact
  end

  def new
    @company_privilege = CompanyPrivilege.new
    @privileges = CategoryCode.where(:category => 'PrivilegeClassification').map(&:name).compact
  end

  def create
    @company_privilege = CompanyPrivilege.new(params[:company_privilege])
    @privileges = CategoryCode.where(:category => 'PrivilegeClassification').map(&:name).compact
    unless !@privileges.include?(params["company_privilege"]["privilege_classification"])
      if @company_privilege.save
        flash[:notice] = "Successfully created company privileges."
        redirect_to [:admin, @company_privilege]
      else
        render :action => 'new'
      end
    else
      flash[:error] = "Privilege classification must be one of the value from the dropdown."
      render :action => 'new'
    end
  end

  def edit
    @company_privilege = CompanyPrivilege.find(params[:id])
    @privileges = CategoryCode.where(:category => 'PrivilegeClassification').map(&:name).compact
  end

  def update
    @company_privilege = CompanyPrivilege.find(params[:id])
    if @company_privilege.update_attributes(params[:company_privilege])
      flash[:notice] = "Successfully updated company privilege."
      redirect_to [:admin, @company_privilege]
    else
      render :action => 'edit'
    end
  end

  def destroy
    @company_privilege = CompanyPrivilege.find(params[:id])
    @company_privilege.destroy
    flash[:notice] = "Successfully destroyed company privileges."
    redirect_to admin_company_privileges_url
  end

  def edit_subscribed_privileges
    @company = Company.find(params[:company_id])
    @subscribed_company_privileges = @company.build_subscribed_company_privileges
  end

  def update_subscribed_privileges
    @company = Company.find(params[:company_id])
    privilege_params = @company.is_a?(Shipper) ? params[:shipper] : params[:service_provider]
    if @company.update_privileges(privilege_params)
      flash[:notice] = "Successfully updated information."
      redirect_to (@company.is_a?(Shipper) ? admin_shipper_path(@company) : admin_service_provider_path(@company))
    else
      render :action => 'edit_subscribed_privileges'
    end
  end
end