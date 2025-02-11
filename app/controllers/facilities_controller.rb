# == Schema Information
#
# Table name: facilities
#
#  id                                             :integer          not null, primary key
#  name                                           :string(255)
#  phone_number                                   :string(255)
#  company_id                                     :integer
#  created_at                                     :datetime
#  updated_at                                     :datetime
#  address_line1                                  :string(255)
#  address_line2                                  :string(255)
#  address_line3                                  :string(255)
#  city                                           :string(50)
#  state                                          :string(50)
#  pin                                            :string(8)
#  creator_id                                     :integer
#  updater_id                                     :integer
#  fax_number                                     :string(20)
#  is_primary                                     :boolean
#  is_address_book                                :boolean
#  is_ship_to_address                             :boolean          default(FALSE)
#  is_ship_from_address                           :boolean          default(FALSE)
#  primary_user_id                                :integer
#  is_booking_address                             :boolean          default(FALSE)
#  district                                       :string(30)
#  facility_category_id                           :integer
#  provides_weighing_service                      :boolean          default(FALSE)
#  tin                                            :string(25)
#  track_inventory                                :boolean
#  is_trans_shipment_facility                     :boolean          default(FALSE)
#  inventory_facility_id                          :integer
#  track_inventory_by_location                    :boolean
#  country_code                                   :string(2)
#  printer                                        :string(255)      default("none")
#  code                                           :string(64)
#  is_product_invoice_required_for_consignments   :boolean          default(FALSE)
#  is_consignment_value_required_for_consignments :boolean          default(FALSE)
#  is_ref1_required_for_consignments              :boolean          default(FALSE)
#  is_ref2_required_for_consignments              :boolean          default(FALSE)
#  geo_fence_radius                               :integer
#  gst_no                                         :string(255)
#  invoice_facility_id                            :integer
#
# Indexes
#
#  index_facilities_on_city                   (city)
#  index_facilities_on_company_id_and_city    (company_id,city)
#  index_facilities_on_inventory_facility_id  (inventory_facility_id)
#

class FacilitiesController < DesktopController
  # before_action :management_login_required
  before_action :set_menu_to_settings
  before_action :get_facility,              :only => [:show,:lanes, :edit, :update, :destroy, :edit_calendar, :update_calendar]
  before_action :get_pickup_calendar,       :only => [:edit_calendar, :update_calendar]
  before_action :set_is_address_book
  before_action :set_second_level_menu
  before_action :management_or_manage_permission
  before_action :only =>  [:index, :new, :edit, :show, :edit_calendar] {|f| f.authorize_filter([:manage_branches], current_user.is_management?)} 
  before_action only: [:dashboard] { |f| f.authorize_filter([:can_access_facility_dashboard]) }

  def index
    if current_user.is_management?
      f = current_user.employed_by.branches_or_addresses(@is_address_book)
    else
      f = current_user.facilities
    end
    @facilities = f.sort_by(&:created_at).reverse.paginate :page => params[:page]
    #initialize_map(@facilities)

    if @is_address_book
      render :action => "address_book.html.erb"
    else
      render :action => "index.html.erb"
    end
  end

  def show
    if shipper?
      #initialize_map([@facility], zoom_level=7,focus=true)
      render :action => "show.html.erb"
    elsif service_provider?
      @service_provider = current_user.employed_by
      @audits = @facility.viewable_audits
      # initialize_map([@facility])
      # show_hubs([@facility.city])
      render :action => "service_provider_show.html.erb"
    end
  end

  def lanes
    @service_provider = current_user.employed_by
    @lanes = @service_provider.find_lanes_for(@facility).paginate :page => params[:page], :per_page => 30
    @lane = @service_provider.lanes.build(:origin_coordinate_id => @facility.coordinate.try(:id))
    # initialize_map([@facility])
    # show_hubs([@facility.city])
    # show_lanes(@lanes)
  end
  
  def new
    @facility = current_user.employed_by.facilities.new
  end

  def dashboard
    # company_customer_ids = @current_company.primary_customer_ids
    # customer_ids = has_privilege?(:search_consignment_across_facilities) ? company_customer_ids : (@current_user.subscribed_customer_ids.present? ? company_customer_ids & @current_user.subscribed_customer_ids : [])
    # @customer_list = Company.where(id: customer_ids).map{|c| {label: "#{c.name} #{c.code.present? ? '('+c.code+')' : '' }", value: c.id}}.unshift({label: "Select", value: ""})
    @customer_list = current_user.react_shipper_list
    render layout: "application_react"
  end

  def edit
  end
  
  def create
    @facility = current_user.employed_by.facilities.new(params[:facility])
    set_is_address_book; set_second_level_menu # hack
    if @facility.save
      redirect_to ({:is_address_book => @facility.is_address_book}.merge(:action => 'index'))
    else
      render :action => "new" 
    end
  end
  
  def update
    current_user.subscribed_customer_facilities_clear_cache
    if @facility.update_attributes(params[:facility])
       redirect_to facility_path(@facility)
    else
       render :action => "edit"
    end
  end
  
  def destroy
    # NOTE Safeguard; one can't delete the primary facility.
    current_user.subscribed_customer_facilities_clear_cache
    if @facility.is_primary
      flash[:notice] = "Sorry, primary facility can not be deleted"
    elsif @facility.has_inventory?
      flash[:notice] = "Sorry, facility has inventory and can not be deleted"
    else
      begin
        @facility.shift_users_to_primary_facility
        @facility.destroy
        flash[:notice] = "Successfully destroyed facility."
      rescue ShipxException => e
        flash[:error] = e.message
      end
    end
    redirect_to ({:is_address_book => @facility.is_address_book}.merge(:action => 'index'))
  end

  def edit_calendar
  end

  def update_calendar
    current_user.subscribed_customer_facilities_clear_cache
    @calendar.calendar_exceptions.map(&:destroy) if @calendar.new_record?
    @calendar.attributes = params[:calendar]
    if @pickup_calendar.save && @calendar.save
      if @calendar.not_working?
        @pickup_calendar.destroy
        @calendar.destroy
      end
      redirect_to facility_path(@facility)
    else
      render :edit_calendar
    end
  end

  def update_pickup_and_delivery_calendar
    current_user.subscribed_customer_facilities_clear_cache
    facilities_pickup_calendar = params['facilities_pickup_calendar']
    begin
      facilities_pickup_calendar.each do |k,v| 
        provided_service_option_id = v[:provided_service_option_id].to_i 
        @pickup_calendar = get_facility.pickup_calendars.find_by_provided_service_option_id(provided_service_option_id) || get_facility.pickup_calendars.build(provided_service_option_id: provided_service_option_id)
        @pickup_calendar.update_attributes(v)        
      end
      flash[:notice] = "Successfully updated."
      redirect_to request.referer
    rescue Exception => e
      flash[:error] = "#{e.message}"
      redirect_to request.referer
    end
  end

  def search
    @search_result = true
    @display_query = params[:q]
    q = params[:q]
    if q.present?
      query = "(company:#{current_company.id}) AND (#{q})"
      search = ActsAsXapian::Search.new([Facility], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      facilities = search.results.collect { |result| result[:model] }.compact rescue []
      @facilities = facilities.sort_by(&:created_at).reverse.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE rescue []
    else
      @facilities = []
    end
    # initialize_map(@facilities)
    render :action => 'index'
  end

  def customer_gst_number_for_facility
    gst_number = Facility.where(id: params["facility_id"]).last.try(:gst_no)
    render :json=> { data: gst_number  }
  end

  private

  def get_facility
    @facility = current_user.employed_by.facilities.find(params[:id])
  end

  def get_pickup_calendar
    pso_list = current_company.provided_service_option_list(true)
    @provided_service_option_id = pso_list.detect { |pso_name, pso_id| pso_id.to_s == params[:provided_service_option_id] }.try(:last) if params[:provided_service_option_id].present?
    @provided_service_option_id ||= pso_list.first.last
    @pickup_calendar = @facility.pickup_calendars.find_by_provided_service_option_id(@provided_service_option_id) || @facility.pickup_calendars.build(provided_service_option_id: @provided_service_option_id)
    @calendar = @pickup_calendar.calendar || @pickup_calendar.build_calendar_with_defaults
  end 

  def set_is_address_book
    if params[:is_address_book] == 'true'
      @is_address_book = true
    elsif @facility && @facility.is_address_book == true
      @is_address_book = true
    else
      @is_address_book = false
    end
  end

  def set_second_level_menu
    @show_second_level_menu = true
    if service_provider? || shipper?
      if @is_address_book
        @selected_nav_link = "address_book"
      else
        @selected_nav_link = "facilities"
      end
    elsif current_user.is_tt?
      @selected_nav_link = "admin/staffs"
    end
  end
end
