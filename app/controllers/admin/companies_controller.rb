class Admin::CompaniesController < DesktopController
  before_filter :admin_login_required

# TODO Delete after testing
=begin
  helper_method :service_provider_or_shipper_index

  # GET /admin/companies
  def index
    @companies = Company.paginate :page => params[:page], :order => 'created_at DESC'

    respond_to do |format|
      format.html # index.html.erb
    end
  end

  # GET /admin/companies/service_providers
  def service_providers
    @companies = ServiceProvider.paginate :page => params[:page], :order => 'created_at DESC'
    @selected_menu = 'service_providers'

    respond_to do |format|
      format.html # index.html.erb
    end
  end

  # GET /admin/companies/shippers
  def shippers
    @companies = Shipper.paginate :page => params[:page], :order => 'created_at DESC'
    @selected_menu = 'shippers'

    respond_to do |format|
      format.html # index.html.erb
    end
  end

  # GET /admin/companies/1
  def show
    @company = Company.find(params[:id])
    set_menu_to_service_providers_or_shippers(@company)

    respond_to do |format|
      format.html # show.html.erb
    end
  end

  def new
    @company = case params[:type]
               when "Shipper": Shipper.new
               when "ServiceProvider": ServiceProvider.new
               end

    @company.build_primary_facility
    @company.build_primary_user
    set_menu_to_service_providers_or_shippers(@company)

    respond_to do |format|
      format.html # new.html.erb
    end
  end

  # GET /admin/companies/1/edit
  def edit
    @company = Company.find(params[:id])
    set_menu_to_service_providers_or_shippers(@company)
  end

  # POST /admin/companies
  def create
    @company = case params[:company][:type]
               when 'ServiceProvider': ServiceProvider.new(params[:company])
               when 'Shipper': Shipper.new(params[:company])
               end
    @facility = Facility.new(params[:facility])
    @user = User.new(params[:user])
    Company.create_with_primary_facility_and_user(@company, @facility, @user)

    set_menu_to_service_providers_or_shippers(@company)

    respond_to do |format|
      if @company.errors.empty? && @facility.errors.empty? and @user.errors.empty?
        format.html { redirect_to service_provider_or_shipper_index(@company) }
      else
        format.html { render :action => "new" }
      end
    end
  end

  # PUT /admin/companies/1
  def update
    @company = Company.find(params[:id])
    @company.update_attributes(params[:company])

    set_menu_to_service_providers_or_shippers(@company)

    respond_to do |format|
      if @company.errors
        format.html { redirect_to service_provider_or_shipper_index(@company) }
      else
        format.html { render :action => "edit" }
      end
    end
  end

  # DELETE /admin/companies/1
  def destroy
    @company = Company.find(params[:id])
    @company.destroy

    set_menu_to_service_providers_or_shippers(@company)

    respond_to do |format|
      format.html { redirect_to service_provider_or_shipper_index(@company) }
    end
  end
=end

  def edit_subscribed_service_categories
    @company = Company.find(params[:id])
    @subscribed_service_categories = @company.build_subscribed_service_categories
  end

  def update_subscribed_service_categories
    @company = Company.find(params[:id])
    subscription_params = @company.is_a?(Shipper) ? params[:shipper] : params[:service_provider]
    if @company.update_service_categories(subscription_params)
      flash[:notice] = "Successfully updated information."
      redirect_to (@company.is_a?(Shipper) ? admin_shipper_path(@company) : admin_service_provider_path(@company))
    else
      render :action => 'edit_subscribed_service_categories'
    end
  end

  protected

  def service_provider_or_shipper_index(company)
    if company.instance_of?(ServiceProvider)
      service_providers_admin_companies_path 
    elsif company.instance_of?(Shipper) 
      shippers_admin_companies_path
    else
      admin_companies_path
    end
  end
end
