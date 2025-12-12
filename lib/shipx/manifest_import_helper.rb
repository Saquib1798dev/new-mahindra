module ManifestImportHelper

	CHALLAN_ATTRIBUTES = [:challan_service_provider_id, :vehicle_number, :driver_name, :driver_mobile_number, :dispatch_date]

	class << self

		def create_manifest_and_lrs_old(trip_attrs, m_stops_attrs=[], lrs_attrs=[], current_user)
			current_company = current_user.company
			Rails.logger.info "Trip Import - Done validation : PID : #{$$} Trip Ref# - #{trip_attrs[:reference_number]}  ----> #{DateTime.now}"
		  Manifest.transaction do
		  	@manifest = current_company.manifests.create!(trip_attrs)
		  	Rails.logger.info "Trip Import - Create Trip-Success : PID : #{$$} Trip# - #{@manifest.number}  ----> #{DateTime.now}"
		  	unless @lane.vehicle_request_only?
		  		lrs_attrs.each_with_index do |lr_attrs, index|
		  			lr_attrs.delete_if{|k,v| ['consignor_facility_name', 'consignee_facility_name'].include?(k.to_s)}
			  		lr = current_company.lrs.new(lr_attrs)
			  		if lr.consignor_address_id.blank? || lr.consignee_address_id.blank?
			  			_orig, _dest = (lrs_attrs.size > 1 && (lrs_attrs.size - 1) == index) ? [@manifest.final_destination_facility, @manifest.origin_facility] : [@manifest.origin_facility, @manifest.final_destination_facility] 
			  			lr.consignor_address_id = lr.consignor_address_id.presence || _orig.try(:id)
			  			lr.consignor_company_id = lr.consignor_company_id.presence || _orig.try(:company_id)
			  			lr.consignee_address_id = lr.consignee_address_id.presence || _dest.try(:id)
			  			lr.consignee_company_id = lr.consignee_company_id.presence || _dest.try(:company_id)
			  		end
			  		raise APIError.new(message: "Origin and Destination can't be same", status: APIError::RecordInvalid) if lr.consignor_address_id == lr.consignee_address_id
			  		flag = lr.save!
			  		@manifest.add_lrs_with_exception([lr.id], lr.consignor_address_id) if flag
			  	end
			  else
			  	@manifest.generate_manifest_stops
			  	@manifest.manifest_stops.update_all(is_predefined_stop: true) if @manifest.manifest_stops.present?
			  	m_stops_attrs.each{|attrs| @manifest.create_manifest_stops_with_attrs({stops: attrs})}
		  	end
			end
		end

		def create_manifest_and_lrs(trip_attrs, m_stops_attrs = [], lrs_attrs = [], current_user)
		  current_company = current_user.company
		  Rails.logger.info "Trip Import - Start validation : PID : #{$$} Trip Ref# - #{trip_attrs[:reference_number]}  ----> #{DateTime.now}"

		  Manifest.transaction do
		    # Create Manifest
		    @manifest = current_company.manifests.create!(trip_attrs)
		    Rails.logger.info "Trip Import - Manifest created successfully: PID : #{$$} Trip# - #{@manifest.number}  ----> #{DateTime.now}"

		    unless @lane.vehicle_request_only?
		      Rails.logger.info "Trip Import - Processing LRs for Manifest: #{@manifest.number} ----> #{DateTime.now}"

		      lrs_attrs.each_with_index do |lr_attrs, index|
		        Rails.logger.info "Trip Import - Processing LR ##{index + 1}: Attributes before cleanup: #{lr_attrs.inspect}"

		        # Remove unnecessary keys
		        lr_attrs.delete_if { |k, _| ['consignor_facility_name', 'consignee_facility_name'].include?(k.to_s) }
		        Rails.logger.info "Trip Import - LR ##{index + 1} Attributes after cleanup: #{lr_attrs.inspect}"

		        lr = current_company.lrs.new(lr_attrs)

		        if lr.consignor_address_id.blank? || lr.consignee_address_id.blank?
		          _orig, _dest = (lrs_attrs.size > 1 && (lrs_attrs.size - 1) == index) ? 
		                          [@manifest.final_destination_facility, @manifest.origin_facility] : 
		                          [@manifest.origin_facility, @manifest.final_destination_facility]

		          lr.consignor_address_id = lr.consignor_address_id.presence || _orig.try(:id)
		          lr.consignor_company_id = lr.consignor_company_id.presence || _orig.try(:company_id)
		          lr.consignee_address_id = lr.consignee_address_id.presence || _dest.try(:id)
		          lr.consignee_company_id = lr.consignee_company_id.presence || _dest.try(:company_id)

		          Rails.logger.info "Trip Import - LR ##{index + 1} addresses assigned: Consignor ID - #{lr.consignor_address_id}, Consignee ID - #{lr.consignee_address_id}"
		        end

		        if lr.consignor_address_id == lr.consignee_address_id
		          Rails.logger.error "Trip Import - LR ##{index + 1} Error: Origin and Destination can't be the same"
		          raise APIError.new(message: "Origin and Destination can't be same", status: APIError::RecordInvalid)
		        end

		        flag = lr.save!
		        Rails.logger.info "Trip Import - LR ##{index + 1} saved successfully: ID - #{lr.id}" if flag

		        if flag
		          @manifest.add_lrs_with_exception([lr.id], lr.consignor_address_id)
		          Rails.logger.info "Trip Import - LR ##{index + 1} added to Manifest #{@manifest.number} with exception handling"
		        end
		      end
		    else
		      Rails.logger.info "Trip Import - Vehicle request only, generating manifest stops for #{@manifest.number}"
		      @manifest.generate_manifest_stops
		      @manifest.manifest_stops.update_all(is_predefined_stop: true) if @manifest.manifest_stops.present?
		      Rails.logger.info "Trip Import - Predefined manifest stops updated for #{@manifest.number}"

		      m_stops_attrs.each_with_index do |attrs, index|
		        @manifest.create_manifest_stops_with_attrs({ stops: attrs })
		        Rails.logger.info "Trip Import - Manifest stop ##{index + 1} created with attributes: #{attrs.inspect}"
		      end
		    end

		    Rails.logger.info "Trip Import - Completed processing for Manifest #{@manifest.number} ----> #{DateTime.now}"
		  end
		end


		def fetch_or_create_manifest_and_add_lrs_old(trip_attrs, m_stops_attrs=[], lrs_attrs=[], current_user)
			current_company = current_user.company
			Rails.logger.info "Planner Import - Done validation : PID : #{$$} Trip Ref# - #{trip_attrs[:reference_number]}  ----> #{DateTime.now}"
		  Manifest.transaction do
		  	@manifest = current_company.manifests.where(id: trip_attrs[:id]).try(:last)	
		  	@manifest = current_company.manifests.where(trip_attrs.try(:slice, 'reference_number','truck_category_id','lane_id','schedule_code', 'procurement_type', 'service_provider_id').map{|k,v| {k => v.presence || [nil, ""]}}.reduce({}, :merge)).try(:last) unless @manifest.present?
		  	unless @manifest.blank? || lrs_attrs.map{|k| k[:lr_id]}.flatten.uniq.reject(&:blank?).present?
		  		raise APIError.new(message: "Trip Already created but passed Lr info is invalid")
		  	end
		  	@manifest = current_company.manifests.create!(trip_attrs) unless @manifest.present?
		  	Rails.logger.info "Planner Import - Create Trip-Success : PID : #{$$} Trip# - #{@manifest.number}  ----> #{DateTime.now}"
		  	unless @lane.vehicle_request_only?
		  		lrs_attrs.each_with_index do |lr_attrs, index|
		  			next if lr_attrs[:lr_id].blank?
		  			if @manifest.manifest_lrs.where(lr_id: lr_attrs[:lr_id]).present? 
		  				raise APIError.new(message: "Already Added to the trip")
		  			end
		  			lr = Lr.find_by_id(lr_attrs[:lr_id])
		  			unless can_add_to_manifest?(lr, @manifest)
		  				raise APIError.new(message: "Unable to add this consignment to trip, Lr Invalid")
		  			end
			  		@manifest.add_lrs_with_exception([lr.id], lr.consignor_address_id) if lr.present?
			  	end
			  else
			  	@manifest.generate_manifest_stops
			  	@manifest.manifest_stops.update_all(is_predefined_stop: true) if @manifest.manifest_stops.present?
			  	m_stops_attrs.each{|attrs| @manifest.create_manifest_stops_with_attrs({stops: attrs})}
		  	end
			end
		end

		def fetch_or_create_manifest_and_add_lrs(trip_attrs, m_stops_attrs = [], lrs_attrs = [], current_user)
		  current_company = current_user.company
		  Rails.logger.info "Planner Import - Start validation: PID : #{$$} Trip Ref# - #{trip_attrs[:reference_number]} ----> #{DateTime.now}"

		  Manifest.transaction do
		    # Try to fetch by ID first
		    @manifest = current_company.manifests.where(id: trip_attrs[:id]).try(:last)
		    Rails.logger.info "Planner Import - Fetched Manifest by ID: #{@manifest&.number || 'Not found'}"

		    # Try to fetch by attributes if not found
		    unless @manifest.present?
		      search_attrs = trip_attrs.try(:slice, 'reference_number','truck_category_id','lane_id','schedule_code', 'procurement_type', 'service_provider_id')
		                                .map { |k,v| { k => v.presence || [nil, ""] } }.reduce({}, :merge)
		      @manifest = current_company.manifests.where(search_attrs).try(:last)
		      Rails.logger.info "Planner Import - Fetched Manifest by attributes: #{@manifest&.number || 'Not found'}"
		    end

		    # Check if manifest exists but LRs are invalid
		    if @manifest.present? && !lrs_attrs.map { |k| k[:lr_id] }.flatten.uniq.reject(&:blank?).present?
		      Rails.logger.error "Planner Import - Manifest already exists but passed LRs are invalid"
		      raise APIError.new(message: "Trip Already created but passed Lr info is invalid")
		    end

		    # Create manifest if not present
		    unless @manifest.present?
		      @manifest = current_company.manifests.create!(trip_attrs)
		      Rails.logger.info "Planner Import - Created new Manifest successfully: #{@manifest.number} ----> #{DateTime.now}"
		    end

		    if !@lane.vehicle_request_only?
		      Rails.logger.info "Planner Import - Processing LRs for Manifest #{@manifest.number}"
		      lrs_attrs.each_with_index do |lr_attrs, index|
		        next if lr_attrs[:lr_id].blank?

		        Rails.logger.info "Planner Import - Processing LR ##{index + 1} with LR ID: #{lr_attrs[:lr_id]}"

		        if @manifest.manifest_lrs.where(lr_id: lr_attrs[:lr_id]).present?
		          Rails.logger.error "Planner Import - LR ID #{lr_attrs[:lr_id]} already added to Manifest #{@manifest.number}"
		          raise APIError.new(message: "Already Added to the trip")
		        end

		        lr = Lr.find_by_id(lr_attrs[:lr_id])
		        unless lr.present? && can_add_to_manifest?(lr, @manifest)
		          Rails.logger.error "Planner Import - Cannot add LR ID #{lr_attrs[:lr_id]} to Manifest #{@manifest.number}: Invalid LR"
		          raise APIError.new(message: "Unable to add this consignment to trip, Lr Invalid")
		        end

		        @manifest.add_lrs_with_exception([lr.id], lr.consignor_address_id)
		        Rails.logger.info "Planner Import - LR ID #{lr.id} added to Manifest #{@manifest.number} successfully"
		      end
		    else
		      Rails.logger.info "Planner Import - Vehicle request only, generating manifest stops for #{@manifest.number}"
		      @manifest.generate_manifest_stops
		      if @manifest.manifest_stops.present?
		        @manifest.manifest_stops.update_all(is_predefined_stop: true)
		        Rails.logger.info "Planner Import - Updated predefined stops for Manifest #{@manifest.number}"
		      end

		      m_stops_attrs.each_with_index do |attrs, index|
		        @manifest.create_manifest_stops_with_attrs({ stops: attrs })
		        Rails.logger.info "Planner Import - Manifest stop ##{index + 1} created with attributes: #{attrs.inspect}"
		      end
		    end

		    Rails.logger.info "Planner Import - Completed processing for Manifest #{@manifest.number} ----> #{DateTime.now}"
		  end
		end


		def create_challan(attrs, current_user)
			current_company = current_user.company
			Challan.transaction do
				raise APIError.new(message: "Can't Procure", status: APIError::RecordInvalid) unless @manifest.can_procure?
				procurement_request = @manifest.procurement_request.presence || @manifest.build_new_procurement_request
				procurement_request.can_request_create_responses = false
    			procurement_request.current_user = current_user
    			procurement_request.save
				if procurement_request.is_a?(Quote) &&  procurement_request.permissions.blank?
				  procurement_request.initialize_permissions
				  procurement_request.permissions.map(&:save)				  
				end
				service_provider    = current_company.valid_vendors_for_procure(procurement_request).find_by_id(attrs[:service_provider_id])
				raise APIError.new(message: "Invalid BA", status: APIError::RecordInvalid) if service_provider.blank?
				response = procurement_request.book_response_now(service_provider)
			      if attrs[:attr_vehicle_number].present? && attrs[:driver1_id].present?
				@challan  = current_company.build_document_from_procurement_response(response)
				@challan.assign_attributes(attrs)
				@challan.create_and_propagate!
			      end
			end
		end

		def dispatch_trip(occurred_at, current_user)
			start_time = Time.current
			Rails.logger.info "[1] [#{start_time}] >>> ENTER dispatch_trip | Manifest: #{@manifest&.id}"
			Manifest.transaction do
				Rails.logger.info "[1.1] Reload manifest and challan"
				Rails.logger.info "Planner Import >>> dispatch_trip>> manifest: #{@manifest.inspect} challan: #{@manifest&.challan&.inspect}"
				Rails.logger.info "[1.1.1] Before reload Manifest: #{@manifest.inspect}"
				fresh_manifest = Manifest.find_by(id: @manifest.id)
				if fresh_manifest
				  @manifest = fresh_manifest
				  Rails.logger.info "[1.1.2] Manifest reloaded successfully: #{@manifest.id}"
				else
				  Rails.logger.warn "[1.1.3] Manifest #{@manifest&.id} not found during reload — keeping stale object."
				end
				facility_ids = current_user.facility_ids
				Rails.logger.info "[1.2] Facility IDs: #{facility_ids}"
				# event_location_facility_id = @manifest.try(:dispatch_pending_facilities, facility_ids).to_a.first
				event_location_facility_id = check_dispatch_pending_facilities(facility_ids).to_a.first
				Rails.logger.info "[1.3] Event facility id: #{event_location_facility_id}"
				raise APIError.new(message: "Unable to Dispatch", status: APIError::RecordInvalid) unless @manifest&.can_be_dispatched?(facility_ids)
				Rails.logger.info "[1.4] Manifest #{@manifest.id} can be dispatched"
				if @manifest&.can_be_confirm?
					Rails.logger.info "[1.5] Manifest can be confirmed — running"
					confirm_before_dispatch_in_import(current_user)
				end
				if @manifest&.invalid_lr_present?
					Rails.logger.info "[1.6] Manifest #{@manifest.id} has invalid LR(s) — calling dispatch_trip"
					compute_rates(current_user) 
				end
				if @manifest.invalid_lr_present?
					Rails.logger.error "[1.7] Manifest still has invalid LR(s): #{@manifest.first_step_trip_errors}"
					raise APIError.new(message: @manifest.first_step_trip_errors, status: APIError::RecordInvalid)
				end
				Rails.logger.info "[1.8] Creating dispatch event for Manifest #{@manifest.id}"
		    # event_hash = {event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(@manifest.class.name, Event::DISPATCHED).try(:id),
		    # 							event_type: "DISPATCHED", event_location_facility_id: event_location_facility_id, occurred_at: occurred_at,
		    #               reported_by: current_user.try(:name), description: @manifest.notes}
		    event_master_record = EventMasterRecord.find_by(
		       entity_type: @manifest.class.name,
		       name: Event::DISPATCHED
		     )
		     event_hash = {
		       event_master_record_id: event_master_record&.id,
		       event_type: "DISPATCHED",
		       event_location_facility_id: event_location_facility_id,
		       occurred_at: occurred_at,
		       reported_by: current_user&.name,
		       description: @manifest.notes
		     }
		    Rails.logger.info "[1.9] Creating dispatch event for Manifest #{event_hash.inspect}"

		    event_hash[:seal_number] = rand(1..10000) if @manifest.seal_number_required?
		    @manifest.dispatch(event_hash)
			end
		  Rails.logger.info "[1.9] <<< EXIT dispatch_trip | Manifest: #{@manifest.id} | Total time: #{(Time.current - start_time).round(2)}s"
		end

		def confirm_before_dispatch_in_import(current_user)
			start_time = Time.current
  		Rails.logger.info "[2] [#{start_time}] >>> ENTER confirm_before_dispatch_in_import | Manifest: #{@manifest.id}"
			Manifest.transaction do
				Rails.logger.info "[2.1] Checking trip level billing"
				if @manifest.lane.trip_level_billing?
					Rails.logger.info "[2.1.1] Trip level billing TRUE — transferring LRs to TripOrder"
					TripOrder.transfer_lrs_charges_to_trip_order!(@manifest, Time.now, TransportOrder::CREATED)
				end
				Rails.logger.info "[2.2] Checking Google API distance eligibility"
				if @manifest.can_record_google_api_distance?
					if SidekiqWorker.is_worker_active?(GoogleApiTripDistanceWorker)
						Rails.logger.info("ManifestImportHelper---confirm_before_dispatch_in_import---GoogleApiTripDistanceWorker---")
						Rails.logger.info "[2.2.1] Enqueueing GoogleApiTripDistanceWorker for Manifest #{@manifest.id}"
						GoogleApiTripDistanceWorker.perform_async(@manifest.id, true, true)
					else
						Rails.logger.info("ManifestImportHelper---confirm_before_dispatch_in_import---DelayedJob---")
						Rails.logger.info "[2.2.2] Scheduling delayed job for google_api_trip_distance"
						@manifest.send_later(:google_api_trip_distance, true, true)
					end
				end
				Rails.logger.info "[2.3] Handling outsourced delivery"
				@manifest.handle_outsourced_delivery({created_id: current_user.try(:id), occurred_at: Time.current}) if @manifest.outsourced_delivery? && @manifest.secondary_service_provider.present?
				Rails.logger.info "[2.4] Auto-generate stops if required"
				@manifest.auto_generate_manifest_stops if @manifest.auto_generate_manifest_stops?
				Rails.logger.info "[2.5] Processing attached vehicle"
				@manifest.challan.try(:process_attached_vehicle) unless @manifest.challan.try(:delivered?) || @manifest.challan.is_a?(Lr)
				Rails.logger.info "[2.6] Creating CONFIRMED event"
				# @manifest.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(@manifest.class.name, Event::CONFIRMED).try(:id), :event_location => current_user.try(:facility).try(:name), :occurred_at => Time.current,:description => "Confirmed the Trip to Dispatch")
				begin
					event_master_record = EventMasterRecord.find_by(
						entity_type: @manifest.class.name,
						name: Event::CONFIRMED
					)
					@manifest.events.create!(
						event_master_record_id: event_master_record&.id,
						event_location: current_user&.facility&.name,
						occurred_at: Time.current,
						description: "Confirmed the Trip to Dispatch"
					)
				rescue ActiveRecord::RecordInvalid => e
					Rails.logger.error "Event validation failed: #{e.record.errors.full_messages.join(', ')}"
				rescue => e
					Rails.logger.error "Event creation error: #{e.class} - #{e.message}"
				end
				Rails.logger.info "[2.6] successfully Creating CONFIRMED event"
				Rails.logger.info "[2.6] Check manifest CONFIRMED #{@manifest.inspect}"
				@manifest.is_confirmed = true
				@manifest.save!
			end
			Rails.logger.info "[2.7] <<< EXIT confirm_before_dispatch_in_import | Manifest: #{@manifest.id} | Total time: #{(Time.current - start_time).round(2)}s"
		end

		def compute_rates(current_user)
			start_time = Time.current
  		Rails.logger.info "[3] [#{start_time}] >>> ENTER compute_rates | Manifest: #{@manifest.id}"
			Manifest.transaction do
				Rails.logger.info "[3.1] Reloading manifest and challan"
        @manifest.reload
        @manifest&.challan&.reload if @manifest&.challan&.present?
        Rails.logger.info "Planner Import >>> compute_rates>> manifest: #{@manifest.inspect} challan: #{@manifest&.challan&.inspect}"
        Rails.logger.info "[3.2] Trip level billing check"
				if @lane.trip_level_billing? && @manifest.trip_order_id.blank?
					Rails.logger.info "[3.2.1] Trip-level billing TRUE — confirming before dispatch"
					@manifest.confirm_before_dispatch(current_user)
					@manifest.reload
					Rails.logger.info "[3.2.2] TripOrder present — computing rate"
					@manifest.trip_order.compute_rate_online if @manifest.trip_order.present?
				else
					Rails.logger.info "[3.3] LR-level computation start"
					@challan.process_attached_vehicle if @challan.attached_vehicle_id.present? && @challan.attached_vehicle_order_id.blank?
					@manifest.lrs.each do |lr|
						Rails.logger.info "[3.3.1] Processing LR #{lr.number} (id: #{lr.id})"
						if lr.contract_id.blank? && lr.automatic_charge_computation_required?
							lr.compute_rate_and_save
							Rails.logger.info "[3.3.1.1] LR #{lr.id} rate computed successfully in #{(Time.current - start_time).round(2)}s"
						end
						Rails.logger.info "[3.3.2] Secondary challan found for LR #{lr.id} (id: #{sec_challan.id})"
						sec_challan = lr.secondary_transport_order
						sec_challan.compute_rate_and_save if sec_challan.present? && sec_challan.contract_id.blank? && sec_challan.automatic_charge_computation_required?
					end
				end
				Rails.logger.info "[3.4] Challan-level computation"
				@challan.compute_rate_and_save if @challan.contract_id.blank? && @challan.attached_vehicle_id.blank?
				Rails.logger.info "[3.4.1] Challan #{@challan.id} rate computed"
        @manifest.reload
        Rails.logger.info "[3.5] Reload manifest and challan after computation"
        @manifest.challan.reload if @manifest.challan.present?
			end
			Rails.logger.info "[3.8] <<< EXIT compute_rates | Manifest: #{@manifest.id} | Total time: #{(Time.current - start_time).round(2)}s"
		end

                def is_trip_type_valid?(trip_type, company)
                  return true unless trip_type.present?
                  company.get_trip_types.detect{|tt| tt.downcase == trip_type.downcase}.present?
                end

        def is_schedule_code_valid?(code, lane)
           return true unless code.present?
           lane.stop_schedules.where(schedule_code: code).present? || code.downcase == Manifest::ADHOC
        end

		def validate_for_create(trip_attrs, m_stops_attrs, lrs_attrs, challan_attrs, current_user)
                  current_company = current_user.company
			errors = []
			raise APIError.new(message: 'Lane input is blank or invalid!', status: APIError::RecordInvalid) if @lane.blank?
			errors << "Trip Service input is blank or invalid!" if trip_attrs[:provided_service_option_id].blank?
			errors << "Trip Vehicle Type input is blank or invalid!" if trip_attrs[:truck_category_id].blank?
			errors << "Trip Type input is blank or invalid!" unless is_trip_type_valid?(trip_attrs[:trip_type], current_company)
			errors << "Trip Schedule invalid" unless is_schedule_code_valid?(trip_attrs[:schedule_code], @lane)
			if @lane.vehicle_request_only?
				if m_stops_attrs.blank?
					errors << "Stops mandatory"
				else
					errors << "Invalid Stops" if m_stops_attrs.detect{|_h| _h[:facility_id].blank?}.present?
				end
			else
				lrs_attrs.each do |lr_attrs, index|
					errors << "Lr Number is mandatory" if lr_attrs[:number].blank?
					errors << "Lr Invoice Number is mandatory" if challan_attrs[:dispatch_date].present? && (lr_attrs[:consignment_invoice_attributes].blank? || lr_attrs[:consignment_invoice_attributes].detect{|k,v| v[:invoice_number].blank?}.present?)
					errors << "Invalid Consignor Address" if lr_attrs[:consignor_address_id].blank? && lr_attrs[:consignor_facility_name].present?
					errors << "Invalid Consignee Address" if lr_attrs[:consignee_address_id].blank? && lr_attrs[:consignee_facility_name].present?
					errors << "Invalid Product #{lr_attrs[:lr_contents_attributes].to_a.map{|k,v| v[:product_name] if v[:product_id].blank?}.join(", ")}" if lr_attrs[:lr_contents_attributes].blank? || lr_attrs[:lr_contents_attributes].detect{|k,v| v[:product_id].blank?}.present?
					errors << "At least one item must be present #{lr_attrs[:lr_contents_attributes].to_a.map{|k,v| v[:product_name] if v[:units].to_i < 1}.join(", ")}" if lr_attrs[:lr_contents_attributes].blank? || lr_attrs[:lr_contents_attributes].detect{|k,v| v[:units].to_i < 1}.present?
					errors << "Unable to determine Service" if lr_attrs[:provided_service_option_id].blank?
					errors << "Origin and Destination can't be same" if @lane.is_round_trip? && lr_attrs[:consignor_address_id] == lr_attrs[:consignee_address_id]
				end
				#New validation for duplicate LRs
				lr_ids = lrs_attrs.map { |lr| lr[:lr_id] }.compact.uniq
				@skip_creation_due_to_duplicate_lrs = false

				if lr_ids.present?
					existing_lrs = ManifestLr.joins(:manifest).where(lr_id: lr_ids).where.not(manifests: { status: 'closed' }).pluck(:lr_id)
					if existing_lrs.any?
					  @skip_creation_due_to_duplicate_lrs = true
					  Rails.logger.info "Skipping trip creation due to duplicate LRs: #{existing_lrs.join(', ')}"
					end
				end
				errors = errors.uniq
			end

			if challan_attrs.values.uniq.reject(&:blank?).present?
          errors << "BA is mandatory" if challan_attrs[:service_provider_id].blank?
        if challan_attrs.reject { |k, v| k.to_s == "service_provider_id" }.values.uniq.reject(&:blank?).present?
          #errors << 'Vehicle Number input is blank or invalid!' if challan_attrs[:attr_vehicle_number].blank? || challan_attrs[:attr_vehicle_number].to_s.match(Vehicle::VEHICLE_NUMBER_FORMAT).blank?
          errors << 'Driver input is blank or invalid!' if challan_attrs[:driver1_id].blank?
        end
      end

			raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
		end

		def create_trip_from_import(attrs, m_stops_attrs=[], lrs_attrs=[], shipper, current_user)
			Rails.logger.info "Trip Import - START : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
			get_lane_and_facilities(attrs[:lane_id])
			trip_attrs, m_stops_attrs, challan_attrs = get_attributes_trip_and_challan_for_create(attrs, m_stops_attrs)
			lrs_attrs = lrs_attrs.map{|lr_attrs| get_attributes_lr_create(lr_attrs, trip_attrs, shipper, current_user)}.select(&:present?) if @lane.present? && !@lane.vehicle_request_only?
		  Rails.logger.info "Trip Import - Got all attrs(create) : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
		  Manifest.transaction do
		  	Rails.logger.info "Trip Import - Validation started : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
				validate_for_create(trip_attrs, m_stops_attrs, lrs_attrs, challan_attrs, current_user)
				if @skip_creation_due_to_duplicate_lrs
				  Rails.logger.info "Trip Import - Skipping creation due to duplicate LRs : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
				  next
				end
				Rails.logger.info "Trip Import - Validation ended : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
		  	create_manifest_and_lrs(trip_attrs, m_stops_attrs, lrs_attrs, current_user)
		  	Rails.logger.info "Trip Import - Manifest and Lr creation Done : PID : #{$$} : Trip# - #{@manifest.try(:number)} Ref# #{attrs[:reference_number]}----> #{DateTime.now}"
		  	create_challan(challan_attrs, current_user) if @manifest.present? && challan_attrs.values.uniq.reject(&:blank?).present?
		  	Rails.logger.info "Trip Import - Challan creation Done : PID : #{$$} : Trip# - #{@manifest.try(:number)} Ref# - #{attrs[:reference_number]} Challan# #{@challan.try(:number)}----> #{DateTime.now}"
		  	if @challan.present? && @challan.dispatch_date.present?
		  		dispatch_date = @challan.dispatch_date
		  		@challan.update_attributes!(dispatch_date: nil)
		  		dispatch_trip(dispatch_date, current_user)
		  		Rails.logger.info "Trip Import - Dispatch Done : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
		  	end
		  end
		  Rails.logger.info "Trip Import - END : PID : #{$$} : Trip# - #{@manifest.try(:number)} ----> #{DateTime.now}"
		end

		def create_trip_from_planner_import(attrs, m_stops_attrs=[], lrs_attrs=[], shipper, current_user)
			Rails.logger.info "Planner Import - START : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
			get_lane_and_facilities(attrs[:lane_id])
			trip_attrs, m_stops_attrs, challan_attrs = get_attributes_trip_and_challan_for_create(attrs, m_stops_attrs)
		  Rails.logger.info "Planner Import - Got all attrs(create) : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
		  Manifest.transaction do
		  	Rails.logger.info "Planner Import - Validation started : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
				validate_for_create(trip_attrs, m_stops_attrs, [], challan_attrs, current_user)
				Rails.logger.info "Planner Import - Validation ended : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
		  	fetch_or_create_manifest_and_add_lrs(trip_attrs, m_stops_attrs, lrs_attrs, current_user)
		  	Rails.logger.info "Planner Import - Manifest and Lr creation Done : PID : #{$$} : Trip# - #{@manifest.try(:number)} Ref# #{attrs[:reference_number]}----> #{DateTime.now}"
		  	@challan = @manifest.try(:challan)
		  	create_challan(challan_attrs, current_user) if @manifest.present? && @challan.blank? && challan_attrs.values.uniq.reject(&:blank?).present?
		  	Rails.logger.info "Planner Import - Challan creation Done : PID : #{$$} : Trip# - #{@manifest.try(:number)} Ref# - #{attrs[:reference_number]} Challan# #{@challan.try(:number)}----> #{DateTime.now}"
		  	if @challan.present? && !@challan.dispatched? && challan_attrs[:dispatch_date].present?
		  		dispatch_date = challan_attrs[:dispatch_date]
		  		dispatch_trip(dispatch_date, current_user)
		  		Rails.logger.info "Planner Import - Dispatch Done : PID : #{$$} : Trip Ref# - #{attrs[:reference_number]} ----> #{DateTime.now}"
		  	end
		  end
		  Rails.logger.info "Planner Import - END : PID : #{$$} : Trip# - #{@manifest.try(:number)} ----> #{DateTime.now}"
		end

		def get_attributes_lr_create(attrs, trip_attrs, shipper, current_user)
			lr_attributes = {}.with_indifferent_access
			return lr_attributes if @lane.blank? || attrs.values.uniq.reject{|r| [nil, true].include?(r)}.blank?
			[:number, :weight, :weight_measure].each{|k|lr_attributes[k] = TranstechHelper.sanitize_xlsx_str(attrs[k])}
			
			_orig = attrs[:consignor_facility_name].present? ? get_facility_for_lane(attrs[:consignor_facility_name]) : attrs[:is_return_lr].present? ? @lane.destination_facility : @lane.origin_facility
			if _orig.present?
				lr_attributes[:consignor_address_id] = _orig.id
				lr_attributes[:consignor_facility_name] = _orig.name
				lr_attributes[:consignor_company_id] = _orig.company_id
				lr_attributes[:consignor_company_name] = _orig.company_name
			else
				lr_attributes[:consignor_facility_name] = attrs[:consignor_facility_name]
			end
			_dest = attrs[:consignee_facility_name].present? ? get_facility_for_lane(attrs[:consignee_facility_name]) : attrs[:is_return_lr].present? ? @lane.origin_facility : @lane.destination_facility
			if _dest.present?
				lr_attributes[:consignee_address_id] = _dest.id
				lr_attributes[:consignee_facility_name] = _dest.name
				lr_attributes[:consignee_company_id] = _dest.company_id
				lr_attributes[:consignee_company_name] = _dest.company_name
			else
				lr_attributes[:consignee_facility_name] = attrs[:consignee_facility_name]
			end

			pso = @lane.provided_service_options.detect{|pso| pso.name.try(:downcase) == TranstechHelper.sanitize_xlsx_str(attrs[:provided_service_option_id]).try(:downcase)}.presence || @lane.provided_service_options.detect(&:is_part_load_service?)
			lr_attributes[:provided_service_option_id] = pso.try(:id)
			lr_attributes[:service_id] = pso.present? ? pso.try(:service_option).try(:service_id) : nil
			lr_attributes[:truck_category_id] = trip_attrs[:truck_category_id] if pso.present? && pso.is_full_load_service?
			lr_attributes[:shipper_id] = shipper.try(:id)
			lr_attributes[:service_provider_id] = current_user.try(:company_id)
			lr_attributes[:ready_for_pickup_at] = Time.zone.parse("#{trip_attrs['manifest_date']}")
			lr_attributes[:creator_id] = current_user.try(:id)
		  lr_attributes[:updater_id] = current_user.try(:id)
		  lr_attributes[:created_through_message] = trip_attrs[:notes]

			lr_attributes[:consignment_invoice_attributes] = {}.with_indifferent_access
			attrs[:invoice_number].to_s.split(',').each_with_index{ |inv_number, index| lr_attributes[:consignment_invoice_attributes]["#{index}"] = {invoice_number: TranstechHelper.sanitize_xlsx_str(inv_number), invoice_date: Date.today}}

			lr_attributes[:lr_contents_attributes] = get_product_attributes_for(attrs, shipper, pso, current_user)
			return lr_attributes
		end

		def get_product_attributes_for(attrs, shipper, pso, user)
			product_name, product_attrs = TranstechHelper.sanitize_xlsx_str(attrs[:product_id]).to_s.strip.downcase, {}.with_indifferent_access
			if product_name.present?
	    	products = Product.find_products_like([shipper], product_name)
	    	products = Product.find_products_like([user.try(:company), Company.transtech], product_name) if products.blank?
	    	product = products.size == 1 ? products.first : products.size > 1 ? products.detect { |c| c.name.to_s.downcase == product_name } : nil
	    	if product.present?
	    		product_attrs["0"] = {product_id: product.try(:id),
															  product_name: attrs[:product_display_name].presence || product.try(:display_name),
															  unit_type: product.try(:unit_type),
															  units:  attrs[:units],
	                              length: product.length,
	                              width:  product.width,
	                              height: product.height,
	                              uom:    product.uom}
	    	else
	    		product_attrs["0"] = {product_id: nil, product_name: product_name}
	    	end
	    elsif pso.present?
	    	pso.service_products.map(&:product).each_with_index do |product, index|
	    		product_attrs["#{index}"] = { product_id: product.try(:id),
	    																  product_name: product.try(:display_name),
	    																  unit_type: product.try(:unit_type),
	    																  units:  attrs[:units].presence || 1,
		                                    length: product.length,
		                                    width:  product.width,
		                                    height: product.height,
		                                    uom:    product.uom}
	    	end
	    else
	    	product_attrs["0"] = {}
	    end
	    return product_attrs
		end

		def get_attributes_trip_and_challan_for_create(attrs, m_stops_attrs=[])
			challan_attrs, trip_attrs = attrs.partition{|k,v| CHALLAN_ATTRIBUTES.map(&:to_s).include?(k)}.map{|_rec|_rec.to_h.with_indifferent_access}

			if challan_attrs[:vehicle_number].present?
				challan_attrs[:attr_vehicle_number] = TranstechHelper.sanitize_xlsx_str(challan_attrs[:vehicle_number].try(:upcase))
			end

			if challan_attrs[:challan_service_provider_id].present?
				challan_attrs[:service_provider_id] = challan_attrs[:challan_service_provider_id]
			end

			if challan_attrs[:driver_mobile_number].present?
				mobile_number, driver_name = TranstechHelper.normalize_phone(TranstechHelper.sanitize_xlsx_str(challan_attrs[:driver_mobile_number]), false), TranstechHelper.sanitize_xlsx_str(challan_attrs[:driver_name])
				d = Driver.where("company_id is null AND mobile_number = ?", mobile_number).last
				d = Driver.create(name: driver_name, mobile_number: mobile_number) if d.blank? && TranstechHelper.valid_mobile_number?(mobile_number) && driver_name.present?
				challan_attrs[:driver1_id] = d.try(:id)
			end
			challan_attrs.delete_if{|k,v| ['vehicle_number', 'driver_mobile_number', 'driver_name', 'challan_service_provider_id'].include?(k)}
			stops_attrs = []
			if @lane.present? && @lane.vehicle_request_only? && m_stops_attrs.present?
				m_stops_attrs.each do |attrs|
					f = get_facility_for_lane(attrs[:facility_id])
					l_ss = @lane_stop_sequences.detect{|ss| ss.facility_id == f.try(:id)}
					attrs[:facility_id]   = f.try(:id)
					attrs[:stop_type] 		= l_ss.try(:is_drop_point?) ? ManifestStop::DROP : ManifestStop::PICKUP
          attrs[:is_predefined] =  false
          stops_attrs << attrs
				end
			end
			return trip_attrs, stops_attrs, challan_attrs
		end

		def get_lane_and_facilities(lane_id)
			@lane = Lane.find_by_id(lane_id)
			@lane_stop_sequences = @lane.try(:stop_sequences)
			@lane_facilities = @lane_stop_sequences.try(:map){|ls| ls.facility}.try(:to_a)

			if @lane.present? && (@lane.single_pick? || @lane.circular_route?)
	      @lane_facilities << @lane.origin_facility
	    end

	    if @lane.present? && (@lane.single_drop? || @lane.circular_route?)
	      @lane_facilities << @lane.destination_facility
	    end
	    @lane_facilities = @lane_facilities.try(:uniq).try(:compact)
		end

		def get_facility_for_lane(name)
			return nil if name.blank?
			@lane_facilities.detect{|f| [f.code.try(:strip).try(:downcase), f.name.try(:strip).try(:downcase)].include?(TranstechHelper.sanitize_xlsx_str(name.downcase))}
		end

    def can_add_to_manifest?(lr, manifest)
      lr.consignment_holds.detect { |ch| ch.stop_action?(:add_to_manifest, manifest: manifest) }.blank? && (!lr.outsourced_lr_pending? || (manifest.lane_consider_draft_lr? && lr.unconfirmed?)) && !manifest&.dispatched? && manifest&.lane.try(:provided_service_options).include?(lr.try(:provided_service_option))
    end

    def check_dispatch_pending_facilities(sp_facility_ids=[])
      @manifest.visible_planned_stops.select { |s| s.dispatchable?(sp_facility_ids) }.map(&:facility_id)
    end
	end

end
