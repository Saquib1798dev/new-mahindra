class DockRecordsController < DesktopController
 before_action :get_dock,        :only => [:vehicle_list_for_dock_in, :record_dock, :cancel_dock_assignment]
 before_action :only => [:index, :vehicle_list_for_dock_in, :record_dock, :cancel_dock_assignment, :get_dock] {|c| c.authorize_filter(:manage_docks) }


	def index
	  @dock_list = Location.where(facility_id: current_user.primary_facility.try(:id) , is_shipping_dock: true)
	end

	def vehicle_list_for_dock_in
	  @vehicle_availability = VehicleAvailability.where(available_at_facility_id: current_user.primary_facility.try(:id)).where(status: [VehicleAvailability::AVAILABLE, VehicleAvailability::GATE_CHECK_IN_ALLOWED, VehicleAvailability::BOOKED])
	  @vehicle_availability = @vehicle_availability.select { |va| va.manifest.is_a?(Manifest) && va.manifest.try(:can_select_trip_for_dock_in?, current_user) } 
    @hamali_vendor_require = @vehicle_availability.any? { |va| va.manifest&.hamali_service.present? }
	  render_facebox_block
	end

	def record_dock
	  va = VehicleAvailability.find_by_id(params[:av_id]) if params[:av_id].present?
	  vehicle = va.vehicle if va.present?
	  manifest  = va.try(:manifest).presence || vehicle.last_active_trip.is_a?(Manifest) ? vehicle.last_active_trip : nil
	  dock_attrs = { vehicle_id: vehicle.id, facility_id: current_user.primary_facility.try(:id), location_id: @dock.id, dock_number: @dock.name, trip_id: manifest.try(:id), act_dock_time: Time.current.to_s, status: DockRecord::DOCK_IN, hamali_vendor_id: params[:hamali_vendor_id] } if vehicle.present?
	    begin
	     recorded = @dock.record_dock!(dock_attrs, manifest, current_user)
        rescue Exception => e
	    end
	    if recorded
	     flash[:notice] = "#{manifest.try(:number)} is assigned to Dock #{@dock.name}."
	     redirect_to dock_records_path
	    else
	    flash[:error] = e.try(:message).present? ? "#{e.message}" : "Unable to assign to Dock."
	    redirect_to vehicle_list_for_dock_in_dock_records_path(id: @dock.id)
	   end
	end

	def cancel_dock_assignment
	  begin
	     @dock.cancel_dock_assignment(current_user)
	     flash[:notice] = "Successfully cancelled this dock assignment."
	  rescue Exception => e
	     flash[:error] = e.message
	  end
	     redirect_to dock_records_path
	 end

	def get_dock
	  @dock = Location.where(id: params[:id] , is_shipping_dock: true).last
	end
end
