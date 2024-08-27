# == Schema Information
#
# Table name: subscribed_drivers
#
#  id         :integer          not null, primary key
#  driver_id  :integer
#  company_id :integer
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
#

class SubscribedDriversController < DesktopController
  before_action :service_provider_login_required
  before_action :get_subscribed_driver, :except => [:index, :search]

  def index
    @subscribed_drivers = current_company.subscribed_drivers.order('id DESC').preload([:driver, :user])
    @subscribed_drivers = @subscribed_drivers.paginate(page: params[:page], per_page: 30)
  end

  def show
    @driver = Driver.find_by_id(@subscribed_driver.try(:driver_id))
    unless @driver
      flash[:notice] = "sorry no driver details found"
      redirect_to subscribed_drivers_path
    end
  end

  def new
    @subscribed_driver = SubscribedDriver.new
    render_facebox_block
  end

  def create
    @subscribed_driver = SubscribedDriver.new(params[:subscribed_driver])
    if @subscribed_driver.save
      flash[:success] = 'Successfully Subscribed Driver'
    else
      flash[:error] = @subscribed_driver.errors.full_messages.safe_join_for_html('<br/>')
    end    
    redirect_to subscribed_drivers_path
  end

  def ajax_create
    @driver = Driver.new(params[:driver])
    @subscribed_driver = SubscribedDriver.new(params[:subscribed_driver])
    respond_to do |format|
      if @subscribed_driver.save
        format.js
      else
        format.js { render_to_facebox :template => "/subscribed_drivers/ajax_new", :msg => @subscribed_driver.errors.full_messages.safe_join_for_html('<br/>') }
      end
    end
  end

  def edit
    render_facebox_block
  end

  def update
    if @subscribed_driver.update_attributes(params[:subscribed_driver])
      flash[:success] = 'Subscribed Driver record updated'
      redirect_to subscribed_drivers_path
    else
      render :action => "edit"
    end
  end

  def destroy
    if @subscribed_driver.present? && @subscribed_driver.destroy
      flash[:notice] = "Subscribed Driver record removed"
    else
      flash[:notice] = "Subscribed Driver record could not be remove"
    end
    redirect_to subscribed_drivers_path
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    search = ActsAsXapian::Search.new([Driver], params[:q].to_s, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
    @subscribed_drivers = current_company.subscribed_drivers.where(driver_id: search.results.map{|r| r[:model].try(:id)}).last(DEFAULT_SEARCH_PAGE_SIZE)
    render :action => 'index'
  end

  protected
    def get_subscribed_driver
      @subscribed_driver = SubscribedDriver.find_by_id(params[:id])
    end
end
