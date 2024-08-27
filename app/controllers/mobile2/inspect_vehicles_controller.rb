class Mobile2::InspectVehiclesController < Mobile2::Mobile2Controller
  layout 'mobile2'

  before_filter :get_vehicle, only:[:vehicle_check_list_detail_link,:populate_header_detail]
  before_filter :only => [:inspect_vehicle_list, :populate_header_detail, :create_data_entry] {|c| c.authorize_filter(:inspect_vehicle_on_handheld)}

  def inspect_vehicle_list
    @check_lists = current_user.get_checklists_for("Vehicle Onboarding",current_user)
    challan = current_company.challans.find_by_id(params[:id]) if params[:id].present?
    params[:vehicle_number], challan_id = challan.vehicle_number, challan.id  if challan.present? && challan.vehicle_number.present?
    v = Vehicle.where(registration_number: params[:vehicle_number]) if params.try(:[], :vehicle_number).present?
    if @check_lists
      if v.present?
        vehicle_check_list_detail_link(challan_id)
      else
         if (params[:vehicle_number].try(:presence).try(:upcase) =~ Vehicle::VEHICLE_NUMBER_FORMAT).nil?
           @inspect_vehicles_lists = last_inspect_vehicles_lists
           flash[:warning] = 'Not Valid' if params[:vehicle_number].try(:presence)
         else
           redirect_to vehicle_check_list_form_mobile2_inspect_vehicles_path(id: @check_lists.first.id,registration_number: params[:vehicle_number],existing_truck_category_id: nil)
         end
      end
    else
      @inspect_vehicles_lists = last_inspect_vehicles_lists
      flash[:warning] = 'Checklist is not defined' if params[:vehicle_number].presence
    end
  end

  def vehicle_check_list_detail_link(challan_id = nil)
    get_vehicle
    @check_lists = current_user.get_checklists_for("Vehicle Onboarding",current_user)
    redirect_to vehicle_check_list_form_mobile2_inspect_vehicles_path(id: @check_lists[0], common_id: @common.id, type: @common.class.name, registration_number: params[:vehicle_number], existing_truck_category_id: @common.try(:truck_category_id) ,challan_id: challan_id)
  end

  def vehicle_check_list_form
    @list_details = CheckListHeader.find(params[:id]).check_list_header_details.where(status:'Active') unless params[:id].blank?
    vehicle = Vehicle.find_by_registration_number(params[:registration_number])
    @default_service_provider = vehicle.try(:defaul_service_provider,current_company_id)
  end

  #show check list header detail form to users
  def populate_header_detail(id,vehicle_id,inspect_type)
    @list_details = CheckListHeader.find(id).check_list_header_details.where(status:'Active')
    respond_to do |format|
      format.html { render 'vehicle_check_list_form' }
      # format.js { render_to_facebox }
    end
  end

  def get_vehicle_number_scan
    redirect_to inspect_vehicle_list_mobile2_inspect_vehicles_path(vehicle_number: params[:vehicle_number])
  end

  def inspect_vehicle_details
    @vehicle = Vehicle.find_by_id params[:vehicle_id]
    subscribed_vehicle_id = @vehicle.try(:subscribed_vehicles).where(company_id: current_company.try(:id)).try(:last).try(:id)
    @inspect_vehicle = []
    @inspect_vehicle = CheckListResponseHeader.where(response_type_id: subscribed_vehicle_id).last.check_list_response_details.order('created_at DESC').all.uniq(&:check_list_header_detail_id) if CheckListResponseHeader.where(response_type_id: subscribed_vehicle_id).present?
    @subscribed_vehicle = @vehicle.try(:subscribed_vehicles).where(company_id: current_company.try(:id)).try(:last)
  end

  def create_data_entry
    create_vehicle
    @vehicle.company_id = current_company.try(:id)
    @vehicle.create_with_subscription
    challan = current_company.challans.find_by_id(params[:challan_id]) if params[:challan_id].present?
    params[:response_type_id] = @vehicle.try(:subscribed_vehicles).where(company_id: current_company.try(:id)).try(:last).try(:id)
    get_lat_lang
    if params[:response_type_id].present?
      subscribed_vehicle = SubscribedVehicle.find_by_id(params[:response_type_id])
      subscribed_vehicle.update_attributes(params[:subscribed_vehicle])
      subscribed_vehicle.create_general_event({creator_id: current_user.id, description: "Vehicle Inspected(#{subscribed_vehicle.last_inspected_status})"})
    end
    if params[:data_entry].blank?
      flash[:error] = "Unable to create check list"
    else
      begin
        CheckListResponseHeader.create_or_check_list_response(params.to_h.remove(:vehicle,:subscribed_vehicle))
         flash[:success] = "Check List created successfully." unless challan.present?
         vehicle = Vehicle.find_by_registration_number(params[:vehicle][:registration_number])
         vehicle.check_in_if_required(params[:service_provider_id],current_user,vehicle.truck_category_id) if vehicle.present?
         vehicle_inspection_status = params[:subscribed_vehicle][:last_inspected_status]
         vehicle_inspection_event(@vehicle,challan,vehicle_inspection_status) if challan.present?
         if challan.present? && vehicle_inspection_status == 'Accepted'
            flash[:success] = "Vehicle Accepted."
         elsif challan.present? && vehicle_inspection_status == 'Rejected'
            flash[:error] = "Vehicle Rejected."
         end
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
      end
    end
    if @vehicle.can_record_dock?(current_user) && vehicle_inspection_status == 'Accepted'
     redirect_to new_mobile2_dock_record_path(:vehicle_number => @vehicle.registration_number, :from_inspect_vehicle => true)
    elsif challan.blank?
    redirect_to  inspect_vehicle_list_mobile2_inspect_vehicles_path
    else
    redirect_to  lrs_list_mobile2_loading_supervisors_path(:id =>params[:challan_id])
    end
  end

   def vehicle_inspection_event(vehicle,challan,vehicle_inspection_status)
     @event = build_new_event(challan)
     if vehicle_inspection_status == 'Accepted'
        @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(challan.class.name, Event::VEHICLE_ACCEPTED).try(:id)
        @event.description = "Vehicle #{vehicle.registration_number} is Accepted."
     else
        @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(challan.class.name, Event::VEHICLE_REJECTED).try(:id)
        @event.description = "Vehicle #{vehicle.registration_number} is Rejected."
     end
     @event.save!
   end

  def create_vehicle
     v =  find_or_create_vehicle(params[:vehicle][:registration_number]) if params[:vehicle][:registration_number].present?
     # redirect_to  inspect_vehicle_list_mobile2_inspect_vehicles_path(:vehicle_number=> v.try(:registration_number) )
  end

private

  def get_vehicle
    @common = Vehicle.find_by_registration_number(params[:vehicle_number])
  end

  def get_user_checklist(type)
    check_list_headers = CheckListHeader.where(cl_type: type)
    return [] if check_list_headers.blank?
    check_list_headers.eager_load(:facility_checklists).where("facility_checklists.facility_id = ?", current_user.facility_id).presence || check_list_headers.where(company_id: current_company, is_default: true).presence || check_list_headers
  end

  def find_or_create_vehicle(number)
    if number.present?
      v = Vehicle.find_by_registration_number(number).presence || Vehicle.new
        v.update_attributes(params[:vehicle])
        v.save
        @vehicle = v
    end
  end

  def get_lat_lang
    params[:lat] = params[:subscribed_vehicle][:last_inspected_lat] if params[:subscribed_vehicle][:last_inspected_lat].present?
    params[:lng] = params[:subscribed_vehicle][:last_inspected_lng] if params[:subscribed_vehicle][:last_inspected_lng].present?
  end

  def last_inspect_vehicles_lists
   last_inspect_vehicles_lists = current_company.subscribed_vehicles.where(last_inspected_by: current_user.try(:id).try(:to_s)).order('updated_at DESC').where('updated_at > ?', 24.hours.ago).map(&:vehicle)
  end

end
