# == Schema Information
#
# Table name: requests
#
#  id                                  :integer          not null, primary key
#  requester_id                        :integer
#  origin_facility_id                  :integer
#  destination_facility_id             :integer
#  is_pickup_from_door                 :boolean
#  is_drop_to_door                     :boolean
#  pickup_requested_at                 :datetime
#  delivery_requested_at               :datetime
#  status                              :string(255)
#  mode                                :string(255)
#  expires_at                          :datetime
#  creator_id                          :integer
#  updater_id                          :integer
#  created_at                          :datetime
#  updated_at                          :datetime
#  weight_measure                      :string(10)
#  volumetric_weight                   :decimal(12, 3)
#  weight                              :decimal(12, 3)
#  pickup_area                         :string(255)
#  delivery_area                       :string(255)
#  payment_mode                        :string(255)
#  additional_notes                    :string(255)
#  additional_email                    :string(255)
#  consignment_value                   :integer
#  additional_mobile                   :string(20)
#  is_booked                           :boolean          default(FALSE)
#  consignee_company_name              :string(255)
#  origin_input                        :string(255)
#  destination_input                   :string(255)
#  consignor_user_id                   :integer
#  consignee_user_id                   :integer
#  consignor_company_name              :string(255)
#  creator_shipper_facility_id         :integer
#  is_full_load                        :boolean          default(FALSE)
#  number_of_trucks_required           :integer
#  ready_for_pickup_at                 :datetime
#  reason_for_closing                  :integer
#  reason_for_closing_additional_text  :string(255)
#  new_response_entered_flag           :boolean          default(FALSE), not null
#  truck_type_id                       :integer
#  truck_size_id                       :integer
#  truck_category_id                   :integer
#  distance                            :integer
#  o_city_id                           :integer
#  d_city_id                           :integer
#  origin_coordinate_id                :integer
#  destination_coordinate_id           :integer
#  consignor_company_id                :integer
#  consignee_company_id                :integer
#  type                                :string(20)
#  requestable_id                      :integer
#  requestable_type                    :string(25)
#  invoice_number                      :string(20)
#  additional_contact_name             :string(30)
#  parent_request_id                   :integer
#  is_consolidated_request             :boolean          default(FALSE)
#  instructions                        :text
#  documentation_ids                   :text
#  origin_region_radius                :integer
#  destination_region_radius           :integer
#  rfp_start_date                      :date
#  rfp_end_date                        :date
#  rfp_due_date                        :date
#  mediator_id                         :integer
#  enroute_location_type               :string(30)       default("no_enroute_location")
#  number_of_pieces                    :string(20)
#  consignment_contents_count          :integer          default(0)
#  service_option_id                   :integer
#  vehicle_availability_id             :integer
#  weight_updated_manually             :boolean
#  destination_country_code            :string(2)
#  origin_country_code                 :string(2)
#  proposal_request_header_id          :integer
#  target_price                        :decimal(12, 3)   default(0.0)
#  is_roundtrip                        :boolean          default(FALSE)
#  response_uom                        :string(255)
#  consignor_name                      :string(100)
#  consignor_email                     :string(50)
#  consignor_phone                     :string(20)
#  consignee_name                      :string(100)
#  consignee_email                     :string(50)
#  consignee_phone                     :string(20)
#  volume                              :decimal(12, 3)
#  volume_measure                      :string(10)
#  is_service_provider_created_request :boolean          default(FALSE)
#
# Indexes
#
#  index_requests_on_invoice_number                       (invoice_number)
#  index_requests_on_parent_request_id                    (parent_request_id)
#  index_requests_on_requestable_id_and_requestable_type  (requestable_id,requestable_type)
#  index_requests_on_status_and_consignee_company_id      (status,consignee_company_id)
#  index_requests_on_status_and_consignor_company_id      (status,consignor_company_id)
#  index_requests_on_status_and_requester_id              (status,requester_id)
#
class QuotesController < RequestsController
  #before_action :redirect_if_mobile
  before_action :login_required,                :only   => [:event_log, :set_quote_invoice_number, :set_consignment_units, :update_reference_number,
                                                            :edit_ready_for_pickup_date,:challans, :update, :new_request, :create_request,:dashboard,
                                                            :auto_complete_for_consignment_content_description, :sh_email_form, :send_email_to_sh,
                                                            :sp_sms_form, :send_sms_to_sp,:edit_payment_mode,:update_payment_mode, :reject_booked_response,
                                                            :reject_booked_response_post, :edit_service_option, :update_service_option, :get_response_by_id,
                                                            :edit_consignor_detail, :update_consignor_detail, :edit_consignee_detail, :update_consignee_detail,
                                                            :edit_shipper_detail, :update_shipper_detail,:edit_reference_number]
  before_action :shipper_login_required,        :only   => [:responses, :new, :create, :edit, :update, :addons, :confirm,
                                                            :assign_new_service_provider, :reassign_service_provider]
  before_action :customer_login_required,       :only   => [:index, :bookings, :initiated_quotes, :search, :bookings_search, :consolidation, :consolidate, :show, :print, :booked_responses, :booking_responses_search]
  before_action :only => [:initiated_quotes] {|c| c.authorize_filter(:view_initiated_quotes) }
  before_action :only => [:booking] {|c| c.authorize_filter(:view_pickup_requests) }
  before_action :only => [:index, :dashboard, :edit, :update, :show, :print] {|c| c.authorize_filter([:view_initiated_quotes, :view_received_quotes, :view_pickup_requests]) }
  before_action :only => [:new, :create, :new_request, :create_request, :turbo_create_request ] {|c| c.authorize_filter(:create_quote) }
  before_action :only => [:booked_responses] {|c| c.authorize_filter(:view_booked_procurement_requests) }
  before_action :set_menu_to_quotes,            :except => [:dashboard,:bookings, :close_popup, :track_shipment, :search]
  before_action :set_menu_to_bookings,          :only   => [:dashboard,:bookings, :event_log, :track_shipment, :bookings_search, :booking_responses_search]
  before_action :localize_ready_for_pickup_at,  :only   => [:process_addons ] # replace "/" with "-" in dates.

  before_action :get_response_by_id,            :only   => [:edit_payment_mode, :edit_service_option, :edit_consignor_detail, :edit_consignee_detail,
                                                            :edit_shipper_detail, :update_payment_mode, :update_service_option, :update_consignor_detail,
                                                            :update_consignee_detail, :update_shipper_detail, :edit_ready_for_pickup_date, :update_ready_for_pickup_date]

  before_action :get_quote,                     :only   => [:show, :addons, :confirm,:update_payment_mode, :edit, :update, :edit_ready_for_pickup_date,:edit_payment_mode, :print,
                                                            :edit_service_option, :update_service_option, :edit_consignor_detail, :update_consignor_detail,:update_reference_number,
                                                            :edit_consignee_detail, :update_consignee_detail, :edit_shipper_detail, :update_shipper_detail, :edit_reference_number]
  before_action :get_booked_quote,              :only   => [:consolidation, :consolidate, :assign_new_service_provider, 
                                                            :reassign_service_provider, :reject_booked_response, :reject_booked_response_post, :event_log ]
  before_action :set_variables_to_goback
  filter_access_to [:new_pickup_request, :create_pickup_request, :reassign_service_provider,:reject_booked_response, 
                    :reject_booked_response_post, :assign_new_service_provider]
  #filter_access_to :all
  #filter_access_to :auto_complete_for_quote_destination_input, :auto_complete_for_quote_origin_input,:auto_complete_for_quote_delivery_area,:auto_complete_for_quote_pickup_area, :require=> :read

  #in_place_edit_for :quote, :invoice_number

  def index
    if shipper? 
      @quotes = current_user.dashboard_quotes(params[:page])
      respond_to do |format|
        format.html { render :action => "index.html.erb" }
      end
    elsif service_provider?
      @dashboard_quotes, @quote_responses = current_user.service_provider_dashboard_quotes(params[:page])
      respond_to do |format|
        format.html { render :action => "service_provider_quotes_dashboard.html.erb" }
      end
    end
  end

  def dashboard
    redirect_to bookings_quotes_path if shipper?
    ql = Quote.where(id: dashboard_query.uniq)
    @system_request_type = params[:system_request_type]
    if @system_request_type == "CONSIGNMENT"
      ql = ql.where(system_request_type: "CONSIGNMENT") 
    else
      vehicle_dashboard(ql)
    end 
  end

  def vehicle_dashboard(ql)
    today = Date.today
    tomorrow = Date.tomorrow
    ql = ql.where(system_request_type: "VEHICLE").preload(procurement_requests: :challans)

    #_requests = ql.where('ready_for_pickup_at > ?', 3.month.ago).where('ready_for_pickup_at < ?', today.beginning_of_day)
    _requests = ql.where('ready_for_pickup_at < ?', today.beginning_of_day)
    @pending_ba_past = _requests.sum { |q| q.no_of_pending_ba.to_i }
    @pending_vehicle_place_past =_requests.sum { |q| q.no_of_pending_vehicle_placed.to_i }
    @pending_vehicle_arrival_past = _requests.sum { |q| q.pending_vehicle_arrival&.size.to_i }
    @pending_dispatch_past = _requests.select { |q| q.pending_dispatch? }.size

    _requests = ql.where('ready_for_pickup_at BETWEEN ? AND ?', today.beginning_of_day, today.end_of_day)
    @pending_ba_today = _requests.sum { |q| q.no_of_pending_ba.to_i }
    @pending_vehicle_place_today = _requests.sum { |q| q.no_of_pending_vehicle_placed.to_i }
    @pending_vehicle_arrival_today = _requests.sum { |q| q.pending_vehicle_arrival&.size.to_i }
    @pending_dispatch_today = _requests.select { |q| q.pending_dispatch? }.size


    _requests = ql.where('ready_for_pickup_at BETWEEN ? AND ?', tomorrow.beginning_of_day, tomorrow.end_of_day)
    @pending_ba_tomorrow = _requests.sum { |q| q.no_of_pending_ba.to_i }
    @pending_vehicle_place_tomorrow = _requests.sum { |q| q.no_of_pending_vehicle_placed.to_i }
    @pending_vehicle_arrival_tomorrow = _requests.sum { |q| q.pending_vehicle_arrival&.size.to_i }
    @pending_dispatch_tomorrow = _requests.select { |q| q.pending_dispatch? }.size

    _requests = ql.where('ready_for_pickup_at > ?', tomorrow.end_of_day)
    @pending_ba_future = _requests.sum{ |q| q.no_of_pending_ba.to_i }
    @pending_vehicle_place_future = _requests.sum { |q| q.no_of_pending_vehicle_placed.to_i }
    @pending_vehicle_arrival_future = _requests.sum { |q| q.pending_vehicle_arrival&.size.to_i }
    @pending_dispatch_future = _requests.select { |q| q.pending_dispatch? }.size
  end

def bookings
  if params[:type].present? && params[:date_criteria].present?
    ql = Quote.where(id: dashboard_query.uniq)
    ql = ql.order("id DESC")
    ql_ids = []
    @system_request_type = params[:system_request_type]
    type = params[:type]
    date_criteria = params[:date_criteria]
    today = Date.today
    tomorrow = Date.tomorrow
    if date_criteria == "today"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at BETWEEN ? AND ?', today.beginning_of_day, today.end_of_day)
    elsif date_criteria == "tomorrow"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at BETWEEN ? AND ?', tomorrow.beginning_of_day, tomorrow.end_of_day)
    elsif date_criteria == "past"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at < ?', today.beginning_of_day)
    elsif date_criteria == "future"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at > ?', tomorrow.end_of_day)
    end

    if type == "pending_ba"
      ql_ids = ql.select{|req| req.pending_ba? }.map(&:id)
    elsif type == "pending_vehicle_place"
      ql_ids = ql.select{|req| req.pending_vehicle_placed? }.map(&:id)
    elsif type == "pending_vehicle_arrived"
      ql_ids = ql.select{|req| req.pending_vehicle_arrival }.map(&:id)
    elsif type == "pending_dispatch"
      ql_ids = ql.select{|req| req.pending_dispatch? }.map(&:id)
    end

    if ql_ids.blank?
      ql_ids = ql.pluck('requests.id')
    end

    if params[:system_request_type] == "CONSIGNMENT"
      ql = ql.where(id: ql_ids, system_request_type: ["CONSIGNMENT", "VEHICLE"])
    else
      ql = ql.where(id: ql_ids, system_request_type: "VEHICLE")
    end
    @quotes = ql.paginate(:page => params[:page])
  else
    if shipper?
      @quotes = current_user.booking_dashboard_quotes(params[:page])
    elsif service_provider?
      @quotes, @responses = [[], []].map(&:paginate)
    end   
  end
  if shipper?
    #@quotes = current_user.booking_dashboard_quotes(params[:page])
    render :action => "bookings.html.erb"
  elsif service_provider?
    # @quotes, @responses = current_user.service_provider_dashboard_quotes(params[:page], true)
    render :action => "service_provider_booking_dashboard.html.erb"
  end
end

def challans
  if params[:type].present? && params[:date_criteria].present?
    ql = Quote.where(id: dashboard_query.uniq)
    type = params[:type]
    date_criteria = params[:date_criteria]
    today = Date.today
    tomorrow = Date.tomorrow

    if date_criteria == "today"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at BETWEEN ? AND ?', today.beginning_of_day, today.end_of_day)
    elsif date_criteria == "tomorrow"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at BETWEEN ? AND ?', tomorrow.beginning_of_day, tomorrow.end_of_day)
    elsif date_criteria == "past"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at < ?', today.beginning_of_day)
    elsif date_criteria == "future"
      ql = ql.where('ready_for_pickup_at is not null AND ready_for_pickup_at > ?', tomorrow.end_of_day)
    end

    if type == "pending_ba"
      ql = ql.select{|req| req.pending_ba? }
    elsif type == "pending_vehicle_place"
      ql = ql.select{|req| req.pending_vehicle_placed? }
    elsif type == "pending_vehicle_arrived"
      ql = ql.select{|req| req.pending_vehicle_arrival }
    elsif type == "pending_dispatch"
      ql = ql.select{|req| req.pending_dispatch? }
    end
  
    chs = ql.map(&:procurement_requests).flatten.map(&:challans).flatten.uniq.reject(&:canceled?)
    if type == "pending_dispatch"
       chs = chs.select{ |ch| ch.vehicle_placed_time.present? && [Lr::DISPATCHED, Lr::DELIVERED].exclude?(ch.state)  }
    elsif type == "pending_vehicle_arrived"
       chs = chs.select{ |ch| ch.vehicle_placed_time.blank?  && [Lr::DISPATCHED, Lr::DELIVERED].exclude?(ch.state)} 
    end
    @challans = chs.paginate(:page => params[:page])
  end
end

def challan_search
  @search_result = true
  @display_query = params[:q]
  @referer = params[:referer]
  query    = params[:q].try(:dup)
  if query.present?
    query = "(customer:(#{current_user.employed_by.id}) AND #{query}"
    search = ActsAsXapian::Search.new([Challan, Lr], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
    challans = search.results.collect { |result| result[:model] }
    @challans = filter_challans(challans).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
  else
    @challans = []
  end
  @challans
  render :action => 'challans'
end

  def edit_payment_mode
    render_facebox_block
  end

  def edit_reference_number
    render_facebox_block
  end

  def update_reference_number
    @quote.invoice_number = params[:quote][:number]
    @quote.save!
    redirect_to quote_path(@quote.id)
  end

  def update_payment_mode
    @quote.update_attributes(params[:quote])
    flash[:notice] = "Payment mode successfully updated"
    if @quote.booked_service_provider_response.present?
      redirect_to pickup_request_path(@quote.id)
    else
      redirect_to quote_response_path(@quote.id, @response.id)
    end
  end

  def fetch_shipper_vehicle_types
    @facility = Facility.find_by_id(params[:facility_id])
    shipper = Company.find(@facility.company_id) if @facility.present?
    @vehicle_attrs = shipper.truck_category_list if shipper.present?
    @vehicle_attrs = (@vehicle_attrs.try(:size).to_i > 1)? @vehicle_attrs : current_company&.truck_category_list
    if @vehicle_attrs.present?
      render json:  @vehicle_attrs
    else
      render json: false
    end
  end

  def fetch_shipper_facilities
    shipper = current_user&.employed_by&.primary_customers&.find_by_id(params["shipper_id"])
    @facilities_list_with_full_name = shipper.present? ? shipper.facility_list_with_full_name : []
  end


  def update_ready_for_pickup_date
    @quote.update_attributes(params[:quote])
    flash[:notice] = "Ready for Pickup date successfully updated"
    if @quote.booked_service_provider_response.present?
      redirect_to pickup_request_path(@quote.id)
    else
      redirect_to quote_response_path(@quote.id, @response.id)
    end
  end

  def edit_shipper_detail
    render_facebox_block
  end

  def update_shipper_detail
    if @quote.creator_shipper_facility_id != params[:quote][:creator_shipper_facility_id]
      if @facility = Facility.find_by_id(params[:quote][:creator_shipper_facility_id])
        begin
          @quote.creator_shipper_facility_id = @facility.id
          @quote.requester_id = @facility.company_id
          @quote.save!
          @quote.destroy_procurement_request
          flash[:notice] = "Shipper successfully updated"
          if @quote.booked_service_provider_response.present?
            redirect_to pickup_request_path(@quote.id)
          else
            redirect_to quote_response_path(@quote.id, @response.id)
          end
        rescue Exception => e
          flash[:error] = e.message
          redirect_to edit_shipper_detail_quote_path(@quote)
        end
      end
    else
      redirect_to quote_response_path(@quote.id, @quote.booked_service_provider_response)
    end
  end

  def edit_service_option
    render_facebox_block
  end

  def update_service_option
    if @quote.booked_service_provider_response.present?
      @quote.booked_service_provider_response.update_attributes(provided_service_option_id: params[:quote][:service_option_id])
    else
      @response.update_attributes(provided_service_option_id: params[:quote][:service_option_id]) if @response.present?
    end
    @quote.service_option_id = ProvidedServiceOption.find_by_id(params[:quote][:service_option_id]).try(:service_option_id)
    @quote.truck_category_id = params[:quote][:truck_category_id] if @quote.is_ftl?
    @quote.number_of_trucks_required = params[:quote][:number_of_trucks_required] if @quote.is_ftl?
    if @quote.save
       @quote.destroy_procurement_request
      flash[:notice] = "Service option successfully updated"
      if @quote.booked_service_provider_response.present?
        redirect_to pickup_request_path(@quote.id)
      else
        redirect_to quote_response_path(@quote.id, @response.id)
      end
    else
      if @quote.is_ftl?
        flash[:error] = "Number of trucks must be specified"
      else
        flash[:error] = "Service option not successfully updated"
      end
      redirect_to edit_service_option_quote_path(@quote)
    end
  end

  def edit_consignor_detail
    render_facebox_block
  end

  def update_consignor_detail
    if params[:quote][:origin_input].present?
      params[:quote][:pickup_area] = "#{params[:quote][:origin_input].split(",").first} [#{params[:quote][:attr_origin_pin]}]"
      params[:quote][:origin_input] = @quote.set_origin_or_delivery_input(params[:quote][:origin_input], params[:quote][:attr_origin_state])
    end
    if @quote.update_attributes(params[:quote])
       @quote.destroy_procurement_request
      flash[:notice] = "Consignor successfully updated"
      if @quote.booked_service_provider_response.present?
        redirect_to pickup_request_path(@quote.id)
      else
        redirect_to quote_response_path(@quote.id, @response.id)
      end
    else
      flash[:error] = "Error in updating Consignor"
      redirect_to edit_consignor_detail_quote_path(@quote)
    end
  end

  def edit_consignee_detail
    render_facebox_block
  end

  def update_consignee_detail
    if params[:quote][:destination_input].present?
      params[:quote][:delivery_area] = "#{params[:quote][:destination_input].split(",").first} [#{params[:quote][:attr_destination_pin]}]"
      params[:quote][:destination_input] = @quote.set_origin_or_delivery_input(params[:quote][:destination_input], params[:quote][:attr_destination_state])
    end
    if @quote.update_attributes(params[:quote])
       @quote.destroy_procurement_request
      flash[:notice] = "Consignee successfully updated"
      if @quote.booked_service_provider_response.present?
        redirect_to pickup_request_path(@quote.id)
      else
        redirect_to quote_response_path(@quote.id, @response.id)
      end
    else
      flash[:error] = "Error in updating Consignee"
      redirect_to edit_consignee_detail_quote_path(@quote)
    end
  end

  def responses
    if shipper? && current_company.show_names
      @quotes    = current_user.dashboard_quotes(params[:page])
      @responses = @quotes.collect { |q| q.responses }.flatten.select { |res| !res.disabled? }.sort { |a, b| a.sortable_status <=> b.sortable_status }
    else
      flash[:error] = "You don't have permission to view this page"
      redirect_to quotes_path
    end
  end

  # GET /quotes/new
  def new
    @quote = current_company.quotes.new
    @quote.consignment_contents.build
  end

  # POST /quotes/create
  def create
    @quote = build_quote 
    if @quote.save
      session[:quote_id] = @quote.id 
      redirect_to addons_quote_path(@quote)
    else
      render :action => "new"
    end
  end

  def show
    @response = @quote.indent_for_shipx_customer? ? @quote.responses.last : @quote.try(:booked_response)
    if shipper? || (service_provider? && show_names?)
      @messages  = @quote.all_message_details_for(current_company)
    else
      flash[:error] = "You don't have permission to view this page"
      redirect_to quotes_path
    end
  end

  def edit
    render_facebox_block
  end

  def update
    if @quote.update_attributes(params[:quote])
      flash[:notice] = "Updated successfully."
    else
      flash[:error] = "Error in updating."
    end
    redirect_to request_referer('quotes', 'update') || quote_path(@quote)
  end

  # GET /quotes/new_pickup_request
  def new_pickup_request
    @quote = current_company.quotes.new
    @quote.consignment_contents.build
  end

  # POST /quotes/create_pickup_request
  def create_pickup_request
    @quote = build_quote 
    if @quote.save
      flash[:notice] = create_safe_text_with_link("Pickup request was created successfully",  @quote.pickup_request_number, quote_path(@quote))
      redirect_to dashboard_quotes_path
    else
      render :action => "new_pickup_request"
    end
  end

  def consolidation
    @request = @quote
    @consolidatable_requests = @request.present? ? @request.consolidatable_requests : []
    if @request.present? && !@request.is_consolidated_request? && @consolidatable_requests.present?
    else
      #flash[:error] = "This request can not be consolidated with other requests"
      redirect_to dashboard_quotes_path
    end
  end

  def consolidate
    request = @quote
    second_request = get_booked_quote(params[:with_request])
    if request.present? && !request.is_consolidated_request? && second_request.present?
      consolidated_request = request.consolidate(second_request, current_user)
      if consolidated_request.present?
        redirect_to quote_response_path(consolidated_request, consolidated_request.booked_service_provider_response)
      else
        redirect_to_bookings_path("Error: could not consolidate requests at this time")
      end
    else
      redirect_to_bookings_path("Error: could not consolidate requests at this time")
    end
  end

  def bookings_search
    quotes = do_search
    @quotes = quotes.select { |q| q.is_booked }.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    if shipper?
      render :action => 'bookings'
    else
      render :action => "service_provider_booking_dashboard.html.erb"
    end
  end

  def booking_responses_search
    quotes = do_search
    @quotes = quotes.select { |q| q.is_booked }.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    if shipper?
      render :action => 'bookings'
    else
      render :action => "service_provider_booked_responses.html.erb"
    end
  end

  def addons
    #new_map()
    #show_directions(@quote)
    render :action => "road_addons.html.erb"
  end

  # TODO "Pincode/Area" is posted as value if a user doesn't enter anything in
  # door delivery/pickup fields, handle this case.
  def confirm
    #@quote = current_user.quotes.select { |q| q.id.to_s == params[:id] }.first
    if @quote.update_attributes(params[:quote])
      flash[:success] = "shipX request# R#{@quote.id} created successfully."
      send_new_quote_email
      redirect_to quotes_path
    else
      flash[:error] = "Error in proccessing add-ons"
      render :action => 'road_addons.html.erb'
    end
  end


  # TODO tmp method, move to correct position soon
  def event_log
    if @quote
      set_variables
    else
      flash[:notice] = "No such booked request found."
      redirect_to bookings_path
    end
  end

  def track_shipment
    @body_id = 'body-logged-out' if !logged_in?
    @selected_nav_link = "tracking"
    @quote = Quote.find_by_tracking_code(params[:tracking_code]) if params[:tracking_code].present?
    if @quote.present?
      set_variables
      render :action => 'event_log'
    else
      flash[:notice] = "No such shipment found." if params[:tracking_code].present?
      render :action => 'track_shipment'
    end
  end

  def reassign_service_provider
    @current_service_provider = @quote.booked_with_service_provider
    render_facebox_block
  end


  # POST
  def assign_new_service_provider
    if @quote.reassign_service_provider(params[:pickup_request_transporter_id])
      flash[:notice] = "Successfully reassigned new transporter."
    else
      flash[:error] = "Sorry, could not reassign transporter due to an error."
    end
    redirect_to bookings_quotes_path
  end

  def reject_booked_response
    @current_service_provider = @quote.booked_with_service_provider
    render_facebox_block
  end

  def reject_booked_response_post
    @reason_for_reject_code = params[:reason_for_reject_code]
    @reason_for_reject_additional_text = params[:reason_for_reject_additional_text]
    begin
      if @reason_for_reject_code.blank?
        @current_service_provider = @quote.booked_with_service_provider
        flash[:error] = "Reason for rejection should be entered."
        if params[:from_ba]
           redirect_to booked_responses_quotes_path
        else
           render :action => 'reject_booked_response'
        end
      elsif @quote.reject_booked_response(@reason_for_reject_code, @reason_for_reject_code)
        if @quote&.requestable&.reference_number.present?
          @requestable = @quote&.requestable
          @trip = @requestable

          if @requestable.is_a?(Manifest) || @requestable.is_a?(Lr)
            @procurement_request = @requestable.procurement_request
          elsif @requestable.is_a?(Quote)
            @procurement_request = @requestable.procurement_requests.compact.uniq
            @manifest = Manifest.find_by_id(params[:trip_id].to_i) if params[:trip_id].present?
            @procurement_request = @manifest.present? ? @procurement_request.last : @procurement_request.first
          elsif @requestable.is_a?(VehicleOrder)
            @procurement_request = @requestable.procurement_request
          end
          if @procurement_request.try(:requires_reprocurement?) && !@manifest.present?
            @procurement_request.destroy
            @procurement_request = nil
            @requestable.reload
          end
          @procurement_request = @requestable.build_new_procurement_request if @procurement_request.blank?
          @procurement_request.can_request_create_responses = false
          @procurement_request.current_user = current_user
          @procurement_request.status = Quote::PROCESSED
          @procurement_request.is_full_load = true

          Rails.logger.info("Kuber procurement_request for challan:  #{@procurement_request.inspect}")

          @procurement_request.save  ### Save Quote


          if @procurement_request.is_a?(Quote) &&  @procurement_request.permissions.blank?
            @procurement_request.initialize_permissions
            @procurement_request.permissions.map(&:save)
          end

          @document = @procurement_request.is_full_load? ? current_company.challans.new : current_company.outgoing_lrs.new
          @document.service_provider_id = @requestable&.service_provider&.id
          # @document.save ### Save Challan
            if @procurement_request.try(:requestable).is_a?(Quote)
              @document.request_id = @procurement_request.id
              @document.all_documents_for_quote_created = @procurement_request.requestable.last_document_for_request?
            end
          @document.build_transport_order_extension.save  ###
          @trip.update_attributes!(from_challan_id: @document.id)
          # @procurement_request.save
          @document.request_id = @procurement_request.id
          Rails.logger.info("Kuber document for challan:  #{@document.inspect}")
          @document.save
        end
        flash[:notice] = "Update successful."
        if params[:from_ba]
           redirect_to booked_responses_quotes_path
        else
           redirect_to quote_responses_path(@quote)
        end
      end
    rescue Exception => e
      flash[:error] = e.message.present? ? e.message : "Sorry, could not undo booking"
      if params[:from_ba]
        redirect_to booked_responses_quotes_path
      else
        redirect_to bookings_quotes_path
      end
    end
  end

  def new_request
    @quote = params[:form_type] == "turbo" ? Quote.new(:is_full_load => false) : current_company.quotes.new(:is_full_load => false)
    render get_new_request_template(params[:form_type])
  end

  # POST /quotes/create
  def create_request
    if params[:form_type] == "turbo"
      turbo_create_request
    else
      @quote = build_quote
      @quote.skip_unit_validation = true if params[:quote][:is_full_load]
      @quote.service_option_id = ProvidedServiceOption.find_by_id(params[:quote][:service_option_id]).try(:service_option_id)
      @quote.is_pickup_request = true if params[:quote][:pickup_request_transporter_id].present?
      @quote.current_user, @quote.can_request_create_responses = current_user, false if params[:quote][:pickup_request_transporter_id].present?
      @quote.status = Request::PROCESSED if params[:quote][:pickup_request_transporter_id].present?
      if @quote.save
        # if @quote.is_not_created_by_shipper? becuase of performance Maxin told to remove in mail by senthil
        #   emails = @quote.shipper.contact_emails.join(", ")
        #   QuoteMailer.delay.creation_notification_to_shipper(@quote, emails) if emails.present?
        # end
         flash[:success] = "shipX request# R#{@quote.id} created successfully."
        redirect_to quotes_path
      else
        @quote.attributes = build_quote.attributes #flushing out all default values set by before create/save
        render :action => "new_request"
      end
    end
  end

  def turbo_create_request
    @quote = Quote.new(params[:quote])
    @quote.skip_unit_validation = true if params[:quote][:is_full_load]
    @quote.service_option_id = ProvidedServiceOption.find_by_id(params[:quote][:service_option_id]).try(:service_option_id)
    @quote.current_user, @quote.can_request_create_responses = current_user, false
    @quote.is_service_provider_created_request = false if @quote.requester.try(:shipx_customer?)
    @quote.o_city_id, @quote.d_city_id = City.city_for(params[:quote][:origin_input]), City.city_for(params[:quote][:destination_input])
    @quote.build_response_for_service_provider(current_company, false)
    if @quote.requester.blank?
      flash[:error] = "Select valid Shipper."
      @quote.attributes = build_quote.attributes
      render get_new_request_template(params[:form_type])
    elsif @quote.save
      # if @quote.is_not_created_by_shipper? becuase of performance Maxin told to remove in mail by senthil
      #   emails = @quote.shipper.contact_emails.join(", ")
      #   QuoteMailer.delay.creation_notification_to_shipper(@quote, emails) if emails.present?
      # end
      if @quote.responses.size == 1 && !@quote.requester.procurement_hold? && (@quote.requester.should_auto_book_requests.present? || @quote.responses.first.try(:service_provider).try(:should_auto_book_requests).present?)
        res = @quote.responses.first
        res.compute_rate_and_save
        @quote.book(res) if res.contract.present? && (res.total_charge.to_f > 0 || res.contract.is_cost_plus_model)
      else
        @quote.responses.map(&:compute_rate_and_save)
      end
      flash[:success] = "shipX request# R#{@quote.id} created successfully."
      redirect_to quotes_path
    else
      flash[:error] = "Unable to create Request."
      @quote.attributes = build_quote.attributes #flushing out all default values set by before create/save
      render get_new_request_template(params[:form_type])
    end
  end

  def update_consignment_contents
    @provided_service_option =  ProvidedServiceOption.find_by_id(params[:provided_service_option_id])
    respond_to do |format|
      format.js
    end
  end

  def edit_ready_for_pickup_date
    if @quote.created?
      render_facebox_block
    else
      flash[:notice] = "You can't edit ready for pickup date for this request now."
    end
  end

  def initiated_quotes
    if current_company.shipx_customer?
     @quotes = current_user.initiated_quotes_for_shipx_customer.paginate(:page => params[:page])
    else
     @quotes = current_user.initiated_quotes.paginate(:page => params[:page])
    end
    render :action => 'index'
  end

  def print
    if shipper? || (service_provider? && show_names?)
      render :layout => 'print'
    else
      flash[:error] = "You don't have permission to view this page"
      redirect_to quotes_path
    end
  end

   def booked_responses
      @dashboard_quotes, @quote_responses = current_user.service_provider_booked_quotes(params[:page])
      respond_to do |format|
        format.html { render :action => "service_provider_booked_responses.html.erb" }
      end
  end
  
  private

  def get_quote(req_id = params[:id])
    get_quote_from_id(req_id)
    if @quote.blank?
      flash[:notice] = "No such request found."
      redirect_to quotes_path
    else
      @quote
    end
  end

  def get_response_by_id
    get_quote(req_id = params[:id])
    @response = @quote.responses.find_by_id(params[:response_id])
  end

  def get_booked_quote(req_id = params[:id])
    get_quote_from_id(req_id)
    if @quote.blank? || !@quote.is_booked
      flash[:notice] = "No such booked request found."
      redirect_to bookings_path
    else
      @quote
    end
  end

  def get_quote_from_id(req_id)
    if shipper? || service_provider?
      @quote = current_user.find_quote(req_id)
    elsif tt?
      @quote = Quote.find(req_id)
    end
		@quote.current_user = current_user if @quote #for use in model
  end

  def dashboard_query
    qt = Quote.where(requests: {status: Request::DASHBOARD_STATUS_ARRAY}).
      where(requests: {requestable_id: nil, requestable_type: nil, is_booked: true}).
      where("requests.ready_for_pickup_at > ?",5.days.ago).
      joins(:quote_service_provider_responses).
      where(responses: {service_provider_id: current_company.id})
    qt = qt.where(responses: {serving_facility_id: current_user.subscribed_facility_ids}) unless current_user.has_privilege?(:search_consignment_across_facilities)
    qt.pluck('requests.id')
  end

  def set_variables
    if @quote
      @booked_service_provider_response = @quote.booked_service_provider_response
      @events = @quote.all_events(current_user)
      @lrs = @quote.lrs if @quote.lrs.present?
      @attachments = @lrs.present? ? @lrs.map { |lr| lr.attachments}.flatten : []
    end
  end
 
  def set_variables_to_goback
    @type = params[:type]
    @date_criteria = params[:date_criteria]
    @system_request_type = params[:system_request_type]
  end

  def filter_challans(challans)
    challans.compact.select { |c| [c.shipper_id, c.consignee_company_id, c.consignee_company_id].include?(current_company.id) &&
                                     check_for_valid_secondary_lr(c)}
  end
  # TODO hack
  def bookings_path
    if current_user.is_tt?
      bookings_admin_quotes_path
    else
      bookings_quotes_path
    end
  end

  def redirect_to_bookings_path(error_message)
    flash[:error] = error_message
    redirect_to bookings_path
  end

  def request_sym_in_params
    :quote
  end

  def get_new_request_template(form_type)
    form_type.present? && ["turbo"].include?(form_type) ? "turbo_new_request" : "new_request"
  end

	def build_quote
		quote = current_company.quotes.build(params[:quote])
    quote.current_user = current_user
    quote
	end

  def set_menu_to_bookings
    if shipper?
      set_menu_to_quotes
    else
      super
    end
  end


end
