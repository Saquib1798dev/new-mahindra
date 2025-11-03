class Admin::ServiceProvidersController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_service_providers

  def index
    # Don't select the rejected service providers.
    @service_providers = ServiceProvider.order("FIELD(id, #{ShipxCustomer.pluck('company_id').join(',')}) DESC, name").paginate :page => params[:page], per_page: 30

    respond_to do |format|
      format.html # index.html.erb
      format.xml  { render :xml => @service_providers }
    end
  end
  
  def show
    @service_provider = ServiceProvider.find(params[:id])
  
    respond_to do |format|
      format.html # show.html.erb
      format.xml  { render :xml => @service_provider }
    end
  end
  
  def new
    @service_provider = ServiceProvider.new
    facility = @service_provider.build_primary_facility
    @service_provider.build_primary_user(facility)

    respond_to do |format|
      format.html # new.html.erb
      format.xml  { render :xml => @service_provider }
    end
  end
  
  def edit
    @service_provider = ServiceProvider.find(params[:id])
  end
  
  def create
    @service_provider = ServiceProvider.new(params[:service_provider])

    respond_to do |format|
      if @service_provider.save
        flash[:notice] = 'Service Provider was successfully created.'
        format.html { redirect_to admin_service_provider_path(@service_provider) }
        format.xml  { render :xml => @service_provider, :status => :created, :location => @service_provider }
      else
        format.html { render :action => "new" }
        format.xml  { render :xml => @service_provider.errors, :status => :unprocessable_entity }
      end
    end
  end
  
  def update
    @service_provider = ServiceProvider.find(params[:id])
  
    respond_to do |format|
      if @service_provider.update_attributes(params[:service_provider])
        flash[:notice] = 'ServiceProvider was successfully updated.'
        format.html { redirect_to admin_service_provider_path(@service_provider) }
        format.xml  { head :ok }
      else
        format.html { render :action => "edit" }
        format.xml  { render :xml => @service_provider.errors, :status => :unprocessable_entity }
      end
    end
  end
  
  def approve
    @service_provider = ServiceProvider.find(params[:id])
    if @service_provider.approve!
      service_provider_user = @service_provider.primary_user
      service_provider_user.generate_password
      service_provider_user.save!
      env = AppRequestConcern.env_url_keyword || Rails.env
      if SidekiqWorker.is_worker_active?(ServiceProviderActivatedWorker)
        Rails.logger.info("Admin::ServiceProvidersController---approve---ServiceProviderActivatedWorker---")
        ServiceProviderActivatedWorker.perform_in(10.seconds, service_provider_user.id, service_provider_user.password, env)
      else
        Rails.logger.info("Admin::ServiceProvidersController---approve---DelayedJob---")
        NotificationMailer.delay.service_provider_activated(service_provider_user, service_provider_user.password, env)
      end
      flash[:notice] = 'Service Provider approved.'
      redirect_to admin_service_provider_path(@service_provider)
    else
      flash[:error] = "Error in approving"
      redirect_to admin_service_provider_path(@service_provider)
    end
  end

  def suspend
    @service_provider = ServiceProvider.find(params[:id])
    if @service_provider.suspend!
      flash[:notice] = 'ServiceProvider suspended.'
    else
      flash[:error] = 'Error in suspending.'
    end
      redirect_to admin_service_provider_path(@service_provider)
  end

  def activate
    @service_provider = ServiceProvider.find(params[:id])
    if @service_provider.activate!
      flash[:notice] = 'ServiceProvider activated.'
    else
      flash[:error] = 'Error in activating.'
    end
    redirect_to admin_service_provider_path(@service_provider)
  end

  def decline
    @service_provider = ServiceProvider.find(params[:id])
    if @service_provider.decline!
      flash[:notice] = "Rejected service provider #{@service_provider.name}."
    else
      flash[:error] = 'Error, could not reject.'
    end
      redirect_to admin_service_providers_path
  end

  def destroy
    @service_provider = ServiceProvider.find(params[:id])
    @service_provider.destroy
  
    respond_to do |format|
      format.html { redirect_to admin_service_providers_url }
      format.xml  { head :ok }
    end
  end

  def search
    search = ActsAsXapian::Search.new([ServiceProvider], params[:q], :limit => 10)
    @total_results = search.matches_estimated
    @suggested_query = search.spelling_correction
    @words_to_highlight = search.words_to_highlight
    service_providers = search.results.collect { |result| result[:model] }.compact
    @service_providers = service_providers.compact.paginate :page => params[:page], :per_page => 10
    @search_result = true
    render :action => 'index'
  end

  private
  
  def set_second_level_menu_to_service_providers
    @show_second_level_menu = true
    @selected_nav_link = 'admin/service_providers'
  end
end
