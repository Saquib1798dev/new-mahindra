class AttachedVehicleOrdersController < DesktopController
  before_filter :service_provider_login_required
  before_filter :set_menu_to_vehicles
  before_filter :find_attached_vehicle_order, only: [:carried_transport_orders]
  # filter_access_to :all

  def carried_transport_orders
    render_facebox_block
  end

  protected

  def find_attached_vehicle_order
    @avo = AttachedVehicleOrder.where("shipper_id = ? OR service_provider_id = ?", current_company.id, current_company.id).find_by_id(params[:id])
    @type = @avo.service_provider_id == current_company.id ? 'provided' : 'leased'
  end

  def set_type
    @type = params[:type].presence.eql?('provided') ? 'provided' : 'leased'
  end
end
