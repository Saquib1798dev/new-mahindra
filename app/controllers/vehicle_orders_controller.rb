class VehicleOrdersController < DesktopController
  before_filter :login_required
  before_filter :set_menu_to_bookings
  before_filter :get_vehicle_order, :only => [:show_vo_dispatch_form]

  def show_vo_dispatch_form
    @event = build_new_event(@vo, {event_location_facility_id: Event.event_location_facility_list(@vo, @current_user,  Event::DISPATCHED).first})
    @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@vo.class.name, Event::DISPATCHED).try(:id)
    render_facebox_block
  end

  protected

  def get_vehicle_order
    @vo = VehicleOrder.find_by_id(params[:id])
  end

end
