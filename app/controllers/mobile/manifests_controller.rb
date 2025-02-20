module Mobile
  class ManifestsController < MobileController
    before_action :get_manifest , only: [:show, :close, :update_close, :dispatch_trip, :check_list, :update_check_list,
                                         :trip, :dispatch_form, :dispatch_update, :manifest_delivery_lrs]
    before_action :get_check_list_header, only: [:show, :index, :dispatch_trip, :check_list]
    filter_access_to :user_trips, require: :manage_trips_on_handheld
    filter_access_to :index, require: :create_trips_on_handheld

    def index
    	@manifests = current_user.all_active_manifests(from_ui=true).where("vehicle_number is not null").order('created_at').limit(10)
    end

    def get_vehicle_number
      vehicle_number = params[:id].presence || params[:manifest].present? && params[:manifest][:vehicle_number]
      if vehicle_number.present?
        vehicle = Vehicle.find_by_registration_number(Vehicle.sanitize(vehicle_number))
        @manifest = current_company.manifests.new(vehicle_number: Vehicle.sanitize(vehicle_number))
        if vehicle.present? && vehicle.try(:attached_vehicles).present?
          at_vehicle = vehicle.attached_vehicles.where(service_receiver_id: current_company_id).where("starts_at <= ? AND ends_at >= ?", Time.zone.now, Time.zone.now - 1.day).last
          if at_vehicle.present?
            redirect_to mobile_trip_new_path(vehicle_number: Vehicle.sanitize(vehicle_number))
          else
            flash[:error] = "Its not Attached Vehicle"
            init_manifest_for_input("get_vehicle_number")
          end
        else
          flash[:error] = "Please enter valid Vehicle Number"
          init_manifest_for_input("get_vehicle_number")
        end
      else
        init_manifest_for_input("get_vehicle_number")
      end
    end

    def new
      vehicle = Vehicle.find_by_registration_number(Vehicle.sanitize(params[:vehicle_number]))
      @at_vehicle = vehicle.attached_vehicles.where(service_receiver_id: current_company_id).where("starts_at <= ? AND ends_at >= ?", Time.zone.now, Time.zone.now - 1.day).last if vehicle.present?
      @pr_vehicle_service_reciver_ids = vehicle.attached_vehicles.where(service_provider_id: current_company_id).where("starts_at <= ? AND ends_at >= ?", Time.zone.now, Time.zone.now - 1.day).all.map(&:service_receiver_id) if vehicle.present?
      if @at_vehicle.present?
        @lane_list = current_user.my_lanes.collect{|l| [l.name, l.id, {"data-shipper_id" => l.shipper_id.to_s}] if l.is_pickup_lane || l.is_line_haul_lane}.compact.uniq.unshift(['Select Lane', nil, nil])
        @challan = current_company.challans.new(service_provider_id: @at_vehicle.service_provider_id,
                                                truck_category_id: vehicle.try(:truck_category_id),
                                                attr_vehicle_number: Vehicle.sanitize(params[:vehicle_number]))
      else
        @challan = Challan.new
        flash[:error] = "Unable to create Manifest"
      end
    end

    def create
      if create_manifest.present?
        flash[:notice] = "Successfully created trip #{@manifest.try(:number)}."
        redirect_to mobile_trip_show_path(@manifest)
      else
        flash[:error] = @manifest.present? ? @manifest.try(:errors).try(:to_a).join('<br/>') : "Unable to create trip"
        redirect_to mobile_trip_get_vehicle_number_path
      end
    end

    def show
      if @manifest.present?
      	init_manifest_for_input("show")
      else
        flash[:error] = "Please choose a valid manifest"
        redirect_to mobile_trips_path
      end
    end

    def check_list
      if @check_list_header.present?
        @list_details = @check_list_header.check_list_header_details.where(status:'Active')
      else
        flash[:error] = "Please create valid check list"
        redirect_to mobile_trip_show_path(@manifest)
      end
    end

    def update_check_list
      if params[:cl][:data_entry].blank?
        flash[:error] = "Unable to create check list"
      else
        begin
          CheckListResponseHeader.create_or_check_list_response(params[:cl])
          flash[:notice] = "Check List created successfully for #{@manifest.try(:number)}."
        rescue Exception => e
          flash[:error] = "#{e.to_s}"
        end
      end
      redirect_to mobile_trip_show_path(@manifest)
    end

    def dispatch_trip
      if @check_list.present?
        event_location_facility_id, event_location, location_type = @manifest.default_event_location(current_user)
        event_hash = {event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(@manifest.class.name, Event::DISPATCHED).try(:id),
                      event_location_facility_id: event_location_facility_id, event_location: event_location,
                      occurred_at: params.try(:[], :challan).try(:[], :dispatch_date), reported_by: current_user.try(:name), location_type: location_type, description: 'Mobile dispatch'}
        begin
          event_hash[:seal_number] = @challan.seal_number if @manifest.seal_number_required?
          @manifest.dispatch(event_hash)
          flash[:notice] = "#{@manifest.try(:number)} is Dispatched Successfully."
        rescue Exception => e
          flash[:error] = "#{e.to_s}"
        end        
        redirect_to mobile_trip_show_path(@manifest)
      else
        flash[:error] = "Please fill check list first, before dispatch."
        redirect_to mobile_trip_show_path(@manifest)
      end
    end

    def close
      if @manifest.present?
        init_manifest_for_input("close")
      else
        flash[:error] = "Please choose a valid manifest"
        redirect_to mobile_trips_path
      end
    end

    def update_close
      if @manifest.can_be_close_trip? && (params[:challan][:distance_ran].to_f > 0) && @manifest.raise_seal_number_unload_events(true, false, @challan.seal_number, current_user.facility.name) &&
         @manifest.close_trip_manual(params[:challan])
        flash[:notice] = "Trip# #{@manifest.try(:number)} closed Successfully."
      else
        flash[:notice] = "Unable to close Trip# #{@manifest.try(:number)}"
      end
      redirect_to mobile_trips_path
    end

    def search
      ms = current_user.all_active_manifests(from_ui=true).where("vehicle_number is not null").where("number = ? or reference_number = ? or vehicle_number = ?", params[:number], params[:number], params[:number]).order('created_at').limit(10)
      @manifests = ms.presence || []
      render :action => 'index'
    end

    def user_trips
      @manifests = current_company.manifests.where(status: Manifest::ACTIVE).joins(procurement_request:  :challans)
      @manifests = @manifests.where("transport_orders.driver1_id in (?)", current_user.subscribed_drivers.map(&:driver_id))
      init_manifest_for_input("user_trips")
    end

    def trip
      if @manifest.present?
        init_manifest_for_input("trip")
      else
        flash[:error] = "Please choose a valid manifest"
        redirect_to mobile_manage_trip_index_path
      end
    end

    def dispatch_form
      attrs = {:location_type => 'event_facility', :event_location_facility_id => current_user.facility_id}
      @event = @manifest.events.build(attrs)
      @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@manifest.class.name, Event::DISPATCHED).try(:id)
      init_manifest_for_input("dispatch_form")
    end

    def dispatch_update
      if params[:event][:event_location_facility_id].present? && @manifest.dispatch(params[:event])
        flash[:notice] = "Successfully recorded dispatch"
        redirect_to mobile_manage_trip_index_path
      else
        flash[:notice] = "Can't Dispatch"
        redirect_to mobile_manage_trip_path(manifest_id: @manifest.id)
      end
    end

    def manifest_delivery_lrs
      @lrs = @manifest.added_lrs
      init_manifest_for_input("manifest_delivery_lrs")
    end

    protected

    def get_manifest
      @manifest = current_company.manifests.find_by_id(params[:manifest_id])
      @challan = @manifest.try(:challan)
    end

    def get_check_list_header      
      @check_list_header = CheckListHeader.fetch_active("Vehicle dispatch").first
      @check_list = CheckListResponseHeader.fetch_active("Challan", @manifest.try(:challan).try(:id))
    end

    def create_manifest
      return nil if params[:challan].blank? || params[:manifest].blank?
      attrs = params[:manifest].merge({ lane_id: params[:challan][:service_lane_id], truck_category_id: params[:challan][:truck_category_id],
                                        provided_service_option_id: current_company.provided_service_options_for(transportation=true, is_ftl=true).first.try(:id)})
      Manifest.transaction do
        @manifest = current_company.manifests.new(attrs)
        valid = @manifest.valid?
        if valid
          @manifest.save!
          valid = create_procurement_request.try(:valid?)
          @manifest.destroy if !valid
        end
        valid
      end
    end

    def create_procurement_request
      Quote.transaction do
        procurement_request = @manifest.procurement_request.presence || @manifest.build_new_procurement_request
        procurement_request.can_request_create_responses = false
        procurement_request.current_user = current_user
        procurement_request.save
        if procurement_request.is_a?(Quote) &&  procurement_request.permissions.blank?
				  procurement_request.initialize_permissions
				  procurement_request.permissions.map(&:save)				  
				end
        service_provider = ServiceProvider.find_by_id(params[:challan][:service_provider_id]) if params[:challan].present?
        @response = procurement_request.book_response_now(service_provider)
        create_challan if @response.present?
      end
    end

    def create_challan
      Challan.transaction do        
        challan = current_company.build_document_from_procurement_response(@response)
        attrs = params[:challan].merge({request_id: @response.try(:request_id), due_date: Time.current})
        challan.assign_attributes(attrs)
        challan.create_and_propagate!
        challan
      end
    end

    def init_manifest_for_input(action_view)
      if @manifest.nil?
        @manifest = current_company.manifests.new
      end
      render  :action => action_view
    end

  end
end
