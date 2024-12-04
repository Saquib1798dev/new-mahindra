class AttachedVehicleReplacementsController < DesktopController
	before_action :service_provider_login_required
	before_action :set_menu_to_vehicles
  before_action :find_attached_vehicle
  before_action :set_type

  def index
  	@attached_vehicle_replacements = @attached_vehicle.attached_vehicle_replacements.order("start_date").paginate page: params[:page], per_page: 30
  end

  def new
    @attached_vehicle_replacement = @attached_vehicle.attached_vehicle_replacements.new
    render_facebox_block
  end

  def create
    @attached_vehicle_replacement = @attached_vehicle.attached_vehicle_replacements.new(params[:attached_vehicle_replacement])
    if @attached_vehicle_replacement.set_and_create(current_user)
      flash[:success] = 'Attached vehicle Replacement was successfully created.'
      redirect_to attached_vehicle_replacements_path(attached_vehicle_id: @attached_vehicle, type: @type)
    else
      render :action => "new"
    end
  end

  def edit
    @attached_vehicle_replacement = @attached_vehicle.attached_vehicle_replacements.find_by_id(params[:id])
    render_facebox_block
  end

  def update
    @attached_vehicle_replacement = @attached_vehicle.attached_vehicle_replacements.find_by_id(params[:id])
    @attached_vehicle_replacement.assign_attributes(params[:attached_vehicle_replacement])
    _changes = @attached_vehicle_replacement.changed.map(&:humanize).join(", ")
    if @attached_vehicle_replacement.save
      @attached_vehicle.create_general_event({description: "#{_changes} are changed for #{@attached_vehicle_replacement.try(:vehicle_number)} Replacement"}, current_user)
      flash[:success] = 'Attached vehicle Replacement was successfully updated.'
      redirect_to attached_vehicle_replacements_path(attached_vehicle_id: @attached_vehicle, type: @type)
    else
      render :action => "edit"
    end
  end

  def destroy
    @attached_vehicle_replacement = @attached_vehicle.attached_vehicle_replacements.find_by_id(params[:id])
    if @attached_vehicle_replacement.destroy
      @attached_vehicle.create_general_event({description: "#{@attached_vehicle_replacement.try(:vehicle_number)} Replacement was deleted"}, current_user)
      flash[:notice] = "Attached vehicle Replacement was successfully deleted."
    else 
      flash[:notice] = "Unable to deleted"
    end
    redirect_to attached_vehicle_replacements_path(attached_vehicle_id: @attached_vehicle, type: @type)
  end

  protected

  def find_attached_vehicle
    @attached_vehicle = current_user.attached_vehicles.find(params[:attached_vehicle_id])
  end

  def set_type
    @type = params[:type].presence.eql?('provided') ? 'provided' : 'leased'
  end

end
