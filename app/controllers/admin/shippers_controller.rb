class Admin::ShippersController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_shippers

  def index
    # Don't select the rejected shippers.
    @shippers = Shipper.order("FIELD(id, #{ShipxCustomer.pluck('company_id').join(',')}) DESC, name").paginate :page => params[:page], per_page: 30
    respond_to do |format|
      format.html # index.html.erb
      format.xml  { render :xml => @shippers }
    end
  end
  
  def show
    @shipper = Shipper.find(params[:id])
  
    respond_to do |format|
      format.html # show.html.erb
      format.xml  { render :xml => @shipper }
    end
  end
  
  def new
    @shipper = Shipper.new
    facility = @shipper.build_primary_facility
    @shipper.build_primary_user(facility)

    respond_to do |format|
      format.html # new.html.erb
      format.xml  { render :xml => @shipper }
    end
  end
  
  def edit
    @shipper = Shipper.find(params[:id])
  end
  
  def create
    @shipper = Shipper.new(params[:shipper])
    
    respond_to do |format|
      if @shipper.save 
        flash[:notice] = 'Shipper was successfully created.'
        format.html { redirect_to admin_shipper_path(@shipper) }
        format.xml  { render :xml => @shipper, :status => :created, :location => @shipper }
      else
        format.html { render :action => "new" }
        format.xml  { render :xml => @shipper.errors, :status => :unprocessable_entity }
      end
    end
  end
  
  def update
    @shipper = Shipper.find(params[:id])
  
    respond_to do |format|
      if @shipper.update_attributes(params[:shipper])
        flash[:notice] = 'Shipper was successfully updated.'
        format.html { redirect_to admin_shipper_path(@shipper) }
        format.xml  { head :ok }
      else
        format.html { render :action => "edit" }
        format.xml  { render :xml => @shipper.errors, :status => :unprocessable_entity }
      end
    end
  end

  def approve
    @shipper = Shipper.find(params[:id])
    if @shipper.approve!
      flash[:notice] = 'Shipper approved.'
      redirect_to admin_shipper_path(@shipper)
    else
      flash[:error] = "Error in approving"
      redirect_to admin_shipper_path(@shipper)
    end
  end

  def suspend
    @shipper = Shipper.find(params[:id])
    if @shipper.suspend!
      flash[:notice] = 'Shipper suspended.'
    else
      flash[:error] = 'Error in suspending.'
    end
      redirect_to admin_shipper_path(@shipper)
  end

  def activate
    @shipper = Shipper.find(params[:id])
    if @shipper.activate!
      unless NEW_SIGNUPS_RECEIVE_AUTHENTICATION_CREDENTIALS
        shipper_user = @shipper.primary_user
        shipper_user.generate_password
        shipper_user.save!
        env = AppRequestConcern.env_url_keyword || Rails.env
        if SidekiqWorker.is_worker_active?(ShipperActivatedWorker)
          Rails.logger.info("Admin::ShippersController---activate---ShipperActivatedWorker---")
          ShipperActivatedWorker.perform_async(shipper_user.id, shipper_user.password, env)
        else
          Rails.logger.info("Admin::ShippersController---activate---DelayedJob---")
          NotificationMailer.delay.shipper_activated(shipper_user, shipper_user.password, env)
        end
      end
      flash[:notice] = 'Shipper activated.'
    else
      flash[:error] = 'Error in activating.'
    end
    redirect_to admin_shipper_path(@shipper)
  end

  def decline
    @shipper = Shipper.find(params[:id])
    if @shipper.decline!
      flash[:notice] = "Rejected shipper #{@shipper.name}."
    else
      flash[:error] = 'Error, could not reject.'
    end
      redirect_to admin_shippers_path
  end

  def destroy
    @shipper = Shipper.find(params[:id])
    @shipper.destroy
  
    respond_to do |format|
      format.html { redirect_to admin_shippers_url }
      format.xml  { head :ok }
    end
  end

  # POST
  def search
    search = ActsAsXapian::Search.new([Shipper], params[:q], :limit => 10)
    @total_results = search.matches_estimated
    @suggested_query = search.spelling_correction
    @words_to_highlight = search.words_to_highlight
    @shippers = search.results.collect { |result| result[:model] }.compact
    @shippers = @shippers.paginate :page => params[:page], :per_page => 10

    @search_result = true
    render :action => 'index'
  end

  private
  
  def set_second_level_menu_to_shippers
    @show_second_level_menu = true
    @selected_nav_link = 'admin/shippers'
  end
end
