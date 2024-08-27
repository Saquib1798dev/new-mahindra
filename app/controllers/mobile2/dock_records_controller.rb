class Mobile2::DockRecordsController < Mobile2::Mobile2Controller
  layout 'mobile2'

  before_filter :get_vehicle, only:[:new]

 def new
   @dock_record = @vehicle.present? ? DockRecord.new(vehicle_id: @vehicle.id) : DockRecord.new
  if ["false", nil].include?(params[:from_inspect_vehicle] )
   @check_list = current_user.get_checklists_for("Dock In",current_user).first
   @list_details = CheckListHeader.find(@check_list.try(:id)).check_list_header_details.where(status:'Active') if @check_list.present?
  end
 end

 def record_dock
  @vehicle   = Vehicle.find_by_registration_number(params[:dock_record][:vehicle_number])
  @va        = @vehicle.try(:vehicle_availability)
  @dock      = Location.find(params[:dock_record][:location_id])
  @manifest  = @va.try(:manifest).presence || @vehicle&.last_active_trip.is_a?(Manifest) ? @vehicle&.last_active_trip : nil
  dock_attrs = params[:dock_record].merge(vehicle_id: @vehicle.id, trip_id: @manifest.try(:id),  dock_number: @dock.name, act_dock_time: Time.current.to_s, status: DockRecord::DOCK_IN, hamali_vendor_id: params[:hamali_vendor_id]) if @vehicle.present?
  
      begin
        unless @dock.record_dock!(dock_attrs, @manifest, current_user)
         flash[:warning] = "Unable to record dock in."
        else
          event = @manifest.events.where(event_type: Event::DOCKED).where(event_location_facility_id: dock_attrs["facility_id"].to_i).last
          params[:response_type_id] = event.try(:id)
          CheckListResponseHeader.create_or_check_list_response(params.to_h) if params["data_entry"].present?
          flash[:success] = "Dock in recorded successfully."
        end
      rescue Exception => e
        flash[:warning] = "#{e.to_s}"
      end
  if params[:from_inspect_vehicle] == "true" && e.try(:message).blank?
   redirect_to inspect_vehicle_list_mobile2_inspect_vehicles_path
  else
   v_no = params[:from_inspect_vehicle] == "true" ? @vehicle.registration_number : ""
   redirect_to new_mobile2_dock_record_path(:vehicle_number => v_no, from_inspect_vehicle: params[:from_inspect_vehicle])
  end
 end

 def get_vehicle_details
     vehicle_number = params[:vehicle_number]
    if vehicle_number.present?
      vehicle = Vehicle.find_by_registration_number(Vehicle.sanitize(vehicle_number))
        if vehicle.present?
          if vehicle&.last_active_trip.present? && vehicle&.last_active_trip.is_a?(Manifest)
             _vandor_list = vehicle.last_active_trip&.get_hamali_vendors(current_user)
             hamali_service_name = vehicle.try(:last_active_trip)&.hamali_service&.name
          end
          render json: {vehicle_type: vehicle.truck_category_name, manifest_number: vehicle.last_active_trip.try(:number), hamali_vendor_list: _vandor_list, hamali_service_name: hamali_service_name }
        else
          render json:  false
        end
    else
      render json:  false
    end
  end
 

private

  def get_vehicle
    @vehicle = Vehicle.find_by_registration_number(params[:vehicle_number])
  end
end