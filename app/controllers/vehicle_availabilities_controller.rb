# == Schema Information
#
# Table name: vehicle_availabilities
#
#  id                       :integer          not null, primary key
#  service_provider_id      :integer
#  creator_company_id       :integer
#  vehicle_id               :integer
#  vehicle_number           :string(15)
#  truck_category_id        :integer
#  available_date           :datetime
#  expiry_date              :datetime
#  available_at_facility_id :string(255)
#  available_at_city        :string(50)
#  available_at_state       :string(50)
#  coordinate_id            :integer
#  driver_name              :string(50)
#  driver_mobile_number     :string(20)
#  lane_id                  :integer
#  current_location         :string(50)
#  status                   :string(15)
#  notes                    :string(255)
#  creator_id               :integer
#  updater_id               :integer
#  created_at               :datetime
#  updated_at               :datetime
#  country_code             :string(2)
#  checkin_time             :datetime
#  ref1                     :string(255)
#  ref2                     :string(255)
#  ref3                     :string(255)
#  ref4                     :string(255)
#  driver_license_number    :string(255)
#  model_number             :string(255)
#  tyre_number              :string(255)
#  ref5                     :string(255)
#  driver_id                :integer
#
# Indexes
#
#  index_vehicle_availabilities_on_status      (status)
#  index_vehicle_availabilities_on_vehicle_id  (vehicle_id)
#

class VehicleAvailabilitiesController < DesktopController
  # extend Authorization::AuthorizationInController::ClassMethods
  before_action :service_provider_login_required
  before_action :set_menu_to_vehicles
  before_action :get_current_company
  filter_access_to [:index, :new, :create, :edit]

  def index
    is_check_in = (params[:check_in].present? && params[:check_in] == 'false') ? false : true
    @vehicle_availabilities = @current_company.vehicle_availabilities_dashboard(current_user, is_check_in)
  end

  def new_check_in_form
    @vehicle_availability = @current_company.created_vehicle_availabilities.build(:checkin_time => Time.current)
  end

  def new
    @vehicle_availability = @current_company.created_vehicle_availabilities.build(:available_date => Time.current)
  end

  def create
    begin
    @vehicle_availability = Vehicle.record_availability(params[:vehicle_availability][:vehicle_number],
                                                        params[:vehicle_availability][:truck_category_id],
                                                        params[:vehicle_availability].merge({creator_company_id: current_company.id}))
    rescue Exception => e
       flash[:error] = e.message
    end
    vehicle_number = Vehicle.sanitize(params[:vehicle_availability][:vehicle_number])
    vehicle = Vehicle.find_by_registration_number(vehicle_number)
    v_availability = vehicle.try(:vehicle_availability)
    if e.try(:message).blank? && @vehicle_availability.errors.blank?
      if v_availability.status == VehicleAvailability::GATE_CHECK_IN_ALLOWED || v_availability.status == VehicleAvailability::AVAILABLE
          description = "Gate check-in Vehicle #{vehicle.vehicle_number}"
          vehicle.last_active_trip.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(vehicle.last_active_trip.class.name, Event::GENERAL).try(:id),
                           :occurred_at => Time.current,
                           :event_location => vehicle.vehicle_availability.available_at_facility.try(:full_name),
                           :reported_by => current_user.try(:name),
                           :description => description
                          ) if vehicle.last_active_trip.present? && vehicle.last_active_trip.is_a?(Manifest)
      end
      flash[:notice] = "Added vehicle status"
      redirect_to vehicle_availabilities_path(check_in: params[:vehicle_availability][:is_check_in])
    else
      if @vehicle_availability.blank?
        @vehicle_availability = vehicle.vehicle_availability || vehicle.build_vehicle_availability(vehicle_number: vehicle.registration_number, truck_category_id: vehicle.truck_category_id)
      end
      _action = params[:vehicle_availability][:is_check_in] == 'true' ? 'new_check_in_form' : 'new'
      render :action => _action
    end
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    check_in = params[:check_in]
    if params[:q].present? && params[:q].size > 4
      q = "company:#{current_company.id} #{params[:q]}"
      search = ActsAsXapian::Search.new([VehicleAvailability], q, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      @vehicle_availabilities = search.results.collect { |result| result[:model] }
    else
      @vehicle_availabilities = []
    end
    @vehicle_availabilities = @vehicle_availabilities.compact.select{|va| va.is_check_in.to_s == check_in.to_s}
    render :action => 'index'
  end

  def show
    @creator_view = true
    @vehicle_availability = @current_company.created_vehicle_availabilities.find_by_id(params[:id])
    if @vehicle_availability.blank?
      @creator_view = false
      @vehicle_availability = VehicleAvailability.find(params[:id])
    end
    if @vehicle_availability.status == VehicleAvailability::GATE_CHECK_IN_ALLOWED
      @check_list_response_header =  CheckListResponseHeader.last_checklist_response_for("Gate CheckIn", @vehicle_availability.vehicle)
      @check_list_header = @check_list_response_header.try(:check_list_header)
      @list_details =  @check_list_header.check_list_header_details.where(status:'Active')  if @check_list_header.present?
    elsif @vehicle_availability.status == VehicleAvailability::GATE_CHECK_OUT_ALLOWED
      @check_list_response_header =  CheckListResponseHeader.last_checklist_response_for("Gate CheckOut", @vehicle_availability.vehicle)
      @check_list_header = @check_list_response_header.try(:check_list_header)
      @list_details =  @check_list_header.check_list_header_details.where(status:'Active')  if @check_list_header.present?    
    else
      @list_details = nil
    end 
    render_facebox_block
  end

  def edit
    @vehicle_availability = @current_company.created_vehicle_availabilities.find_by_id(params[:id])
  end

  def update
    @vehicle_availability = @current_company.created_vehicle_availabilities.find_by_id(params[:id])
    if @vehicle_availability.update_attributes(params[:vehicle_availability])
      _flash_message = params[:vehicle_availability][:is_check_in] == 'true' ? "Checked-in status" : "Availability"
      flash[:notice] = "Changed Vehicle #{_flash_message}"
      redirect_to vehicle_availabilities_path(check_in: params[:vehicle_availability][:is_check_in])
    else
      render :action => 'edit'
    end
  end

  def checkin_form
    @vehicle_availability = @current_company.created_vehicle_availabilities.find_by_id(params[:id])
    render_facebox_block
  end

  def checkin
    @vehicle_availability = @current_company.created_vehicle_availabilities.find_by_id(params[:id])
    if @vehicle_availability.update_attributes(params[:vehicle_availability])
      flash[:notice] = "Vehicle checked in"
      redirect_to vehicle_availabilities_path
    else
      render :action => 'checkin_form'
    end
  end

  def gate_pass_print
    @vehicle_availability = @current_company.created_vehicle_availabilities.find_by_id(params[:id])
    print_template_name = @vehicle_availability.gate_pass_print_template(@current_company)
    render_print(print_template_name, @vehicle_availability.gate_pass_print_xml(@current_user), [User.find(@vehicle_availability.creator_id).employed_by.id].compact)
  end

  def cancel_vehicle
    @vehicle_availability = @current_company.created_vehicle_availabilities.find_by_id(params[:id])
    if @vehicle_availability.present? && 
        ( (@vehicle_availability.is_check_in? && @vehicle_availability.update_attributes(status: VehicleAvailability::AVAILABLE, is_check_in: false)) ||
           @vehicle_availability.update_attributes(:status => VehicleAvailability::CANCELED) )
      _msg = params[:check_in]=='true' ? "Check-In" : "Availability"
      flash[:notice] = "Vehicle #{_msg} canceled"
    else
      flash[:notice] = "Failed to cancel vehilce availability"
    end
    redirect_to vehicle_availabilities_path(check_in: params[:check_in])
  end

  protected

  def get_current_company
    @current_company = current_company
  end

  def get_service_provider
    @service_provider = params[:service_provider_id].present? ?
                        current_company.vendors.find_by_id(params[:service_provider_id]) :
                        current_company
  end

end
