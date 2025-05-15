# == Schema Information
#
# Table name: attached_vehicles
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  service_receiver_id :integer
#  vehicle_id          :integer
#  contract_id         :integer
#  starts_at           :datetime
#  ends_at             :datetime
#  facility_id         :integer
#  created_at          :datetime
#  updated_at          :datetime
#  driver_id           :integer
#  target_distance     :decimal(12, 3)
#  target_distance_uom :string(255)
#
# Indexes
#
#  index_attached_vehicles_on_vehicle_id  (vehicle_id)
#

class AttachedVehiclesController < DesktopController
  before_action :service_provider_login_required
  before_action :only => [:index, :show, :new, :edit, :create, :update, :destroy, :vehicle_orders, :dynamic_vehicles] {|c| c.authorize_filter(:can_view_attached_vehicles) }
  before_action :set_menu_to_vehicles
  before_action :find_attached_vehicle, only: [:show, :edit, :update, :destroy, :carried_transport_orders, :recompute_form, :recompute, :dynamic_vehicles]
  before_action :set_type, only: [:index, :create, :new, :fetch_contracts, :search, :vehicle_orders, :recompute_form, :recompute, :dynamic_vehicles]
  # filter_access_to :all

  def index
    expired = params[:expired].present? && params[:expired].to_s == 'true'
    @attached_vehicles = @current_user.attached_vehicle_dashboard(@type, expired).order('id desc').paginate(page: params[:page], per_page: 30)
  end

  def show
    render_facebox_block
  end

  def update_invoice_number
    attached_vehicle_oreder = AttachedVehicleOrder.find_by_id(params[:id])
    if attached_vehicle_oreder.update_attributes(params[:invoice])
      flash[:notice] = "Successfully updated."
      render json: { success: "Successfully updated" }.as_json
    else
      flash[:error] = attached_vehicle_oreder.errors.first.try(:last) || "Unable to update."
      render json: { error: "Unable to updated" }.as_json
    end
  end

  def new
    @attached_vehicle = AttachedVehicle.new
  end

  def edit
    # Removing this check for edit of attached vehicles (Amar's request)

    # if @attached_vehicle.in_use?
    #   flash[:notice] = "Attached vehicle in use, can't be edited"
    #   redirect_to attached_vehicles_path
    # end
  end

  def create
    @attached_vehicle = AttachedVehicle.new(params[:attached_vehicle].merge({@type == 'provided' ? 'service_provider_id' : 'service_receiver_id' => current_company.id}))
    @attached_vehicle.type = @type

    if @attached_vehicle.save
      flash[:success] = 'Attached vehicle was successfully created.'
      redirect_to attached_vehicles_path(type: @type)
    else
      render :action => "new"
    end
  end

  def update
    if @attached_vehicle.update_attributes(params[:attached_vehicle])
      flash[:success] = 'Attached vehicle was successfully updated.'
      redirect_to attached_vehicles_path(type: @type)
    else
      render :action => "edit"
    end
  end

  def destroy
    if @attached_vehicle.in_use?
      flash[:notice] = "Attached vehicle in use, cannot be deleted"
    else
      @attached_vehicle.destroy
      flash[:notice] = "Attached vehicle record deleted"
    end

    redirect_to attached_vehicles_path(type: @type)
  end

  def fetch_contracts
    @pos = params[:_pos]
    @contracts = current_company.attached_vehicle_contracts_for(params[:company_id], @type.eql?('leased') ? 'vendor' : 'customer')
    respond_to do |format|
      format.js
    end
  end

  def carried_transport_orders
    @avo = @attached_vehicle.attached_vehicle_orders.find(params[:avo])
    render_facebox_block
  end


  #older code
  # def search
  #   @search_result = true
  #   @display_query = params[:q]
  #   @referer = params[:referer]
  #   expired = params[:expired].present? && params[:expired].to_s == 'true'
  #   if @display_query.present? && @display_query.length > 3
  #     if @type.eql?('leased')
  #         results = AttachedVehicle.joins(:service_provider).where(service_receiver_id: current_company.id).eager_load(:vehicle).where("vehicles.registration_number like ? OR companies.name like ? OR attached_vehicles.name like ?", "%#{@display_query}%", "%#{@display_query}%","%#{@display_query}%").all
  #     else
  #         results = AttachedVehicle.joins(:service_receiver).where(service_provider_id: current_company.id).eager_load(:vehicle).where("vehicles.registration_number like ? OR companies.name like ? OR attached_vehicles.name like ?", "%#{@display_query}%", "%#{@display_query}%","%#{@display_query}%").all
  #     end
  #     if results.blank?
  #       search = ActsAsXapian::Search.new([AttachedVehicle], @display_query, limit: DEFAULT_SEARCH_PAGE_SIZE, sort_by_ascending: false)
  #       results = search.results.collect { |r| r[:model] }
  #     end
  #   else
  #     results =[]
  #   end
  #   if results.size == 0
  #     @attached_vehicles = []
  #   elsif @type.eql?('leased')
  #     @attached_vehicles = current_user.active_attached_vehicles(expired).where(service_receiver_id: current_company.id).where(id: results)
  #   else
  #     @attached_vehicles = current_user.active_provided_vehicles(expired).where(service_provider_id: current_company.id).where(id: results)
  #   end
  #   render action: 'index', expired: params[:expired]
  # end

  #updated search
  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    expired = params[:expired].present? && params[:expired].to_s == 'true'
    if @display_query.present? && @display_query.length > 3
      if @type.eql?('leased')
        results = AttachedVehicle.joins(:service_provider)
                                 .eager_load(:vehicle)
                                 .where(service_receiver_id: current_company.id)
                                 .where("vehicles.registration_number like ? OR companies.name like ? OR attached_vehicles.name like ?", "%#{@display_query}%", "%#{@display_query}%", "%#{@display_query}%")
      else
        results = AttachedVehicle.joins(:service_receiver)
                                 .eager_load(:vehicle)
                                 .where(service_provider_id: current_company.id)
                                 .where("vehicles.registration_number like ? OR companies.name like ? OR attached_vehicles.name like ?", "%#{@display_query}%", "%#{@display_query}%", "%#{@display_query}%")
      end
    else
      results = []
    end
  
    if results.size == 0
      @attached_vehicles = []
    elsif @type.eql?('leased')
      @attached_vehicles = current_user.active_attached_vehicles(expired).where(service_receiver_id: current_company.id).where(id: results.pluck(:id))
    else
      @attached_vehicles = current_user.active_provided_vehicles(expired).where(service_provider_id: current_company.id).where(id: results.pluck(:id))
    end
  
    render action: 'index', expired: params[:expired]
  end
  

  def vehicle_orders
    @attached_vehicle = AttachedVehicle.find_by_id(params[:attached_vehicle_id])
    @orders = @attached_vehicle.try(:attached_vehicle_orders).paginate(page: params[:page], per_page: 30)
    @type = params[:type]
  end

  def dynamic_vehicles
    @dynamic_vehicles = @attached_vehicle.try(:dynamic_attached_vehicles).paginate(page: params[:page], per_page: 30)
  end

  def recompute_form
    render_facebox_block
  end

  def recompute
    param = params[:attached_vehicle]
    if @attached_vehicle.contract.present?
      start_date,end_date = @attached_vehicle.start_end_date_is_within_contract_validity
    if param[:starts_at].between?(start_date, end_date) && param[:ends_at].between?(start_date, end_date)
      if SidekiqWorker.is_worker_active?(RecomputeAttachedVehicleWorker)
        Rails.logger.info("vehicle---RecomputeAttachedVehicleWorker---")
        RecomputeAttachedVehicleWorker.perform_async(
          @attached_vehicle.class.name,
          @attached_vehicle.id,
          param[:starts_at],
          param[:ends_at],
          param[:type]
        )
        Rails.logger.info("vehicle---recompute async---")
      else
        @attached_vehicle.send_later(
          :recompute,
          param[:starts_at],
          param[:ends_at],
          param[:type]
        )
      end
      if @attached_vehicle.errors.blank?
          flash[:success] = 'Recomputation of charges may take some time, please comeback later.'
        else
          flash[:notice] = 'Unable to re-compute.'
        end
    else
      flash[:notice] = 'Not within contract validity range'
    end
    else
      flash[:notice] = 'Not assigned any contract'
    end
    redirect_to attached_vehicles_path(type: @type)
  end

  protected

  def find_attached_vehicle
    @attached_vehicle = current_user.attached_vehicles.find(params[:id])
    @type = @attached_vehicle.service_provider_id == current_company.id ? 'provided' : 'leased'
  end

  def set_type
    @type = params[:type].presence.eql?('provided') ? 'provided' : 'leased'
  end
end
