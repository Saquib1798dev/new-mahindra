class CustomPrivilegesController < DesktopController
  before_filter :management_login_required
  before_filter :only => [:index, :new, :create, :destory] {|c| c.authorize_filter(:manage_custom_privileges, current_user.is_tt?) }
  before_filter :get_company, :except => [:destroy]

  def index
    @custom_privileges = @company.try(:custom_privileges)
  end

  def new
    @custom_privilege = CustomPrivilege.new
  end

  def create
    @custom_privilege = CustomPrivilege.new(params[:custom_privilege])
    @custom_privilege[:privilege_classification] = 'Custom Privileges'
    @custom_privilege[:company_id] = @company.try(:id)
    if @custom_privilege.save
      redirect_to current_user.is_tt? ? custom_privileges_path(company_id: @company.id) : custom_privileges_path , notice: 'Custom Privilege was successfully created'
    else 
      @custom_privilege[:name] = @custom_privilege.name.sub(CustomPrivilege::PREFIX, '') if @custom_privilege.name.starts_with?(CustomPrivilege::PREFIX)
      render action: "new"
    end
  end

  def destroy 
    @custom_privilege = current_user.is_tt? ? CustomPrivilege.find_by_id(params[:id]) :  current_company.custom_privileges.find_by_id(params[:id])
    @company = @custom_privilege.try(:company) if current_user.is_tt?
    if @custom_privilege.present? && @custom_privilege.destroy
      redirect_to custom_privileges_path, notice: 'Custom Privilege was successfully deleted' unless current_user.is_tt?
      redirect_to custom_privileges_path(company_id: @company.id), notice: 'Custom Privilege was successfully deleted' if current_user.is_tt?
    else 
      redirect_to custom_privileges_path, error: 'Error in deleting custom privilege' unless current_user.is_tt?
      redirect_to custom_privileges_path(company_id: @company.id), error: 'Error in deleting custom privilege' if current_user.is_tt? && @company.present?
      redirect_to admin_service_providers_path if current_user.is_tt? && !@company.present?
    end
  end

  private 
  def get_company
    @company = current_user.is_tt? ? Company.find_by_id(params[:company_id]) : current_company
  end
      
end
