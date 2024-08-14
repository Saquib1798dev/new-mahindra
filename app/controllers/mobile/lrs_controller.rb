module Mobile
  class LrsController < MobileController
    before_filter :set_lr , except: [:record_delivery, :validate_manifest, :record_pod]
    before_filter :set_lr_from_scan , only: [:record_delivery, :record_pod]
    before_filter :set_manifest, only: [:update_secondary, :load_trailer_update, :unload_trailer_update]
    # filter_access_to :record_pickup, require: :record_pickup_on_handheld
    # filter_access_to :record_delivery, require: [:record_delivery_on_handheld, :scan_delivery_on_handheld]
    # filter_access_to :record_pod, require: [:record_pod_on_handheld, :scan_pod_on_handheld]
    # #filter_access_to :record_secondary, require: :record_secondary_on_handheld
    # #filter_access_to :load_trailer, require: :load_trailer_on_handheld
    # #filter_access_to :unload_trailer, require: :unload_trailer_on_handheld
    # filter_access_to :load_trailer_by_package_scan, require: :load_trailer_by_package_scan_on_handheld
    # filter_access_to :unload_trailer_by_package_scan, require: :unload_trailer_by_package_scan_on_handheld

    def record_pickup
      init_lr_for_input("record_pickup")
    end

    def record_delivery
      init_lr_for_input("record_delivery")
    end

    def record_pod
      init_lr_for_input("record_pod")
    end

    def update_pickup
      unless @lr.nil?
        begin
          record_event(Event::PICKED,@lr.origin,"record_pickup")
        rescue Exception =>e
          handle_error(e.message, "record_pickup")
        end
      else
        handle_error("Enter Correct LR", "record_pickup")
      end
    end

    def update_delivery
      _update_delivery("record_delivery")
    end

    def _update_delivery(action_view)
      unless @lr.nil?
        begin
          if !@lr.can_be_delivered?
            raise "Lr Cannot be Delivered"
            render  :action => action_view
          elsif (@lr.temperature_controlled? && params[:lr][:temperature].blank?) || (@lr.late_delivery? && params[:lr][:reason_for_delay_code_id].blank?)
            flash.now[:error] = "Enter Additional Details"
            render  :action => action_view
          elsif @lr.delivery_attempt_status.eql? Lr::DELIVERY_ATTEMPT_SUCCESS_WITH_EXCEPTION
            record_event(Event::DELIVERED_WITH_EXCEPTION,@lr.destination,action_view)
          elsif @lr.delivery_attempt_status.eql? Lr::DELIVERY_ATTEMPT_FAILED
            record_event(Event::DELIVERY_ATTEMPT_FAILED,@lr.destination,action_view)
          else
            record_event(Event::DELIVERED,@lr.destination,action_view)
          end
        rescue Exception =>e
          handle_error(e.message ,action_view)
        end
      else
        handle_error("Enter Correct LR",action_view)
      end
    end

    def update_pod
      _update_pod("record_pod")
    end

    def _update_pod(action_view)
      unless @lr.nil?
        begin
          if @lr.delivered?
            redirect_back_or_default(mobile_attachments_new_path(:attachable_type=>base_model_name(@lr),:attachable_id=>@lr.id, :direct_capture=>true))
          else
            handle_error("Enter Delivered LR",action_view)
          end
        rescue Exception =>e
          handle_error(e.message ,action_view)
        end
      else
        handle_error("Enter Correct LR",action_view)
      end        
    end

    def record_secondary
      init_lr_for_input("record_secondary")
    end

    def update_secondary
      if @manifest.present? && @lr.present? 
        lr_hash = params[:lr]
        if @lr.create_secondary(lr_hash[:secondary_service_provider_id], lr_hash[:secondary_lr_number], false, current_company)
          @lr = nil
          init_lr_for_input("record_secondary")
        else
          flash[:error] = "Error in recording secondary tracking#"
          init_lr_for_input("record_secondary")
        end
      else
        flash[:error] = "Invalid Trip/Lr/Service Provider"
        init_lr_for_input("record_secondary")
      end
    end

    def unload_trailer
      init_lr_for_input("unload_trailer")
    end

    def unload_trailer_update
      if @manifest.present? && @lr.present?
        if @manifest.unload_lrs([@lr], current_user.try(:facility),true)
          @lr = nil
          init_lr_for_input("unload_trailer")
        else
          flash[:error] = "Error in recording trailer unloading"
          init_lr_for_input("unload_trailer")
        end
      else
        flash[:error] = "Invalid Trip/Lr"
        init_lr_for_input("unload_trailer")
      end
    end

    def load_trailer
      init_lr_for_input("load_trailer")
    end

    def load_trailer_update
      if @manifest.present? && @lr.present?
        if @manifest.load_lr(@lr, current_user.try(:facility), current_user,true)
          @lr = nil
          init_lr_for_input("load_trailer")
        else
          flash[:error] = "Error in recording trailer loading"
          init_lr_for_input("load_trailer")
        end
      else
        flash[:error] = "Invalid Trip/Lr"
        init_lr_for_input("load_trailer")
      end
    end

    def load_trailer_by_package_scan
      if request.post? && params[:manifest_number].present?
        t0 = Time.now
        if params['data'].present? && params['murl'].present?
          Rails.logger.info("########## HHT: load_trailer_by_package_scan data passed #{Time.now - t0} #{Time.now}")
          @manifest = Manifest.find_by_number_and_service_provider_id(params[:manifest_number], current_user.company.id)
          #assess_load_unload_package(params['data'], params['murl'])
          @manifest.load_packages_by_scan(JSON.parse(params['data']), current_user)
        else
          Rails.logger.info("########## HHT: load_trailer_by_package_scan no data passed #{Time.now - t0} #{Time.now}")
          @manifest = Manifest.find_by_number_and_service_provider_id(params[:manifest_number], current_user.company.id)
          @pkgs = get_package_details(@manifest, params[:action], current_user.facility_id).try(:flatten).try(:compact) if @manifest.present? && params[:package_label].blank? && (!@manifest.manifest_lrs.all?(&:loaded?) || !@manifest.manifest_lrs.all?(&:dispatched?))
          @loading_facility = get_load_unload_facility(params[:action], params[:package_label], @manifest) if params[:package_label].present?
          if @manifest.blank? || current_user.get_originating_manifest(@manifest.number, {only_parcel: false}).blank?
            @message = params[:manifest_number] + ": Invalid Trip"
            @manifest = nil
          elsif params[:package_label].blank? && @pkgs.blank? && !@manifest.can_be_dispatched?(current_user.facilities.map(&:id))
            @message = params[:manifest_number] + ": Manifest not in dispatchable state or vehicle already part of another trip!"
          elsif @manifest.manifest_lrs.all?(&:loaded?) || @manifest.manifest_lrs.all?(&:dispatched?)
            @message = params[:manifest_number] + ": All lrs of this manifest already loaded!"
          elsif @manifest.lrs.detect{|lr| lr.display_package_items.present? && lr.display_package_items.size != lr.number_of_packages}
            @message = params[:manifest_number] + ": Lr# #{@manifest.lrs.select{|lr| lr.display_package_items.present? && lr.display_package_items.size != lr.number_of_package_labels}.map(&:number).join(', ')} label creation incomplete"
          elsif params[:package_label].blank? && @pkgs.blank?
            @message = params[:manifest_number] + ": No packages to load on this trip!"
          elsif params[:package_label].present?
            if !@manifest.package_loaded?(params[:package_label].strip)
              loaded_at_facility = @loading_facility # TODO: this should be a user input
              unless @manifest.load_package(params[:package_label].strip, loaded_at_facility, current_user,true)
                @message = params[:package_label].strip + ": Package invalid"
              end
            else
              @message = params[:package_label].strip + ": Package already loaded"
            end
          end
        end
        Rails.logger.info("########## HHT: load_trailer_by_package_scan total #{Time.now - t0} #{Time.now}")
        render json: { pkgs: @pkgs.presence || '', message: @message.presence || '', manifest_number: @manifest.try(:number).presence || '', vehicle_number: @manifest.try(:vehicle_number).presence || '' }
      end
    end

    # def assess_load_unload_package(sync_data, a_url)
    #   t0 = Time.now
    #   res = JSON.parse(sync_data)
    #   m_number = res.map{|a| a[2]['value']}.first
    #   @manifest = Manifest.find_by_number_and_service_provider_id(m_number, current_user.company.id)
    #   pkg_info = get_package_labels(res)
    #   acn = (a_url.include?'/load_trailer_by_package_scan') ? 'load_trailer_by_package_scan' : 'unload_trailer_by_package_scan'
    #   m_pkgs = @manifest.manifest_lrs.map(&:manifest_packages).flatten.compact unless @manifest.blank?
    #   fac = get_load_unload_facility(acn, pkg_info.first, @manifest)
    #   m_lrs = @manifest.manifest_lrs
    #   Rails.logger.info("########## HHT: assess_load_unload_package #{acn} before updates #{Time.now - t0} #{Time.now}")
    #   check_package_labels(pkg_info, @manifest.number)
    #   Manifest.transaction do
    #     @manifest.lock!
    #     if acn == 'load_trailer_by_package_scan'
    #       pkg_info.uniq.each do |pkg_no|
    #         @manifest.load_package_1(pkg_no.strip, fac, current_user, m_pkgs)
    #       end
    #       Rails.logger.info("########## HHT: assess_load_unload_package #{acn} after package updates #{Time.now - t0} #{Time.now}")
    #       ManifestLr.where(id: m_lrs).select{ |mlr| !mlr.loaded? }.each do |mlr|
    #         mlr.update_loading_status_by_packages!(fac, current_user,true)
    #       end
    #       Rails.logger.info("########## HHT: assess_load_unload_package #{acn} after mlr updates #{Time.now - t0} #{Time.now}")
    #     else
    #       pkg_info.uniq.each do |pkg_no|
    #         @manifest.unload_package_1(pkg_no.strip, fac, current_user, m_pkgs)
    #       end
    #       Rails.logger.info("########## HHT: assess_load_unload_package #{acn} after package updates #{Time.now - t0} #{Time.now}")
    #       ManifestLr.where(id: m_lrs).select{ |mlr| !mlr.unloaded? }.each do |mlr|
    #         mlr.update_unloading_status_by_package!(fac,true)
    #       end
    #       Rails.logger.info("########## HHT: assess_load_unload_package #{acn} after mlr updates #{Time.now - t0} #{Time.now}")
    #       @manifest.close!(Time.current) if @manifest.reload.manifest_lrs.map(&:status).uniq == ['unloaded'] && @manifest.auto_close_on_unload?(fac.try(:id))
    #     end
    #   end
    #   Rails.logger.info("########## HHT: assess_load_unload_package #{acn} total #{Time.now - t0} #{Time.now}")
    # end

    # def get_package_labels(res)
    #   return [] if res.blank?
    #   lrs = @manifest.lrs
    #   res.map{|a| a[3]['value']}.reject{|a| a.to_s.empty?}.map do |label|
    #     if Lr.fetch_by_package_label(label, @manifest.service_provider_id).present?
    #       label
    #     else
    #       lr = lrs.detect{|lr| lr.number.to_s == label.to_s }
    #       lr.present? ? lr.package_labels.map(&:first) : nil
    #     end
    #   end.flatten.compact
    # end

    # def check_package_labels(pkg_info, mno)
    #   repeated_pkg_msg = "PACKAGE LABEL REPEATED (#{mno}): "
    #   repeated_pkg_labels = pkg_info.group_by(&:capitalize).map {|k,v| [k, v.length] if v.length > 1}.compact.uniq
    #   repeated_pkg_labels.each do |rp, count|
    #     repeated_pkg_msg = repeated_pkg_msg + " Label - #{rp} : #{count} times; "
    #   end
    #   Rails.logger.info(repeated_pkg_msg) unless (repeated_pkg_msg == "PACKAGE LABEL REPEATED (#{mno}): ")
    # end

    def get_load_unload_facility(acn, label, manifest)
      lr = Lr.fetch_by_package_label(label, manifest.service_provider_id)
      m = manifest
      mlr = m.manifest_lrs.find_by_lr_id(lr.id) if lr.present? && m.present?
      return if mlr.blank?
      if acn == 'load_trailer_by_package_scan'
        mlr.sub_manifest.entry_facility
      elsif acn == 'unload_trailer_by_package_scan'
        sp_facility_id = m.get_appropriate_service_provider_facility(current_user).first
        (mlr.loaded_at_facility_id.present? && (mlr.loaded_at.present? && mlr.loaded_at_facility_id == sp_facility_id) || mlr.manifest_packages.map(&:loading_facility_id).try(:flatten).try(:compact).uniq.include?(sp_facility_id)) ? mlr.sub_manifest.entry_facility : mlr.sub_manifest.exit_facility
      end
    end

    def get_package_details(manifest, acn, f_id)
      @acn = acn
      @pkgs = []
      if ((manifest.planned_stops.map(&:service_provider_facility_id) & current_user.facilities.map(&:id)).count > 0)
        a = manifest.get_appropriate_service_provider_facility(current_user)
        manifest.manifest_lrs.each do |manifest_lr|
          @pkgs << manifest_lr.lr.pkg_labels(@acn, manifest, f_id) if manifest.check_user_access(a, manifest_lr, @acn) 
        end
      end
      return @pkgs
    end

    def unload_trailer_by_package_scan
      t0 = Time.now
      if request.post? && params[:manifest_number].present?
        if params['data'].present? && params['murl'].present?
          Rails.logger.info("########## HHT: unload_trailer_by_package_scan data passed #{Time.now - t0} #{Time.now}")
          @manifest = Manifest.find_by_number_and_service_provider_id(params[:manifest_number], current_user.company.id)
          #assess_load_unload_package(params['data'], params['murl'])
          @manifest.unload_packages_by_scan(JSON.parse(params['data']), current_user)
        else
          Rails.logger.info("########## HHT: unload_trailer_by_package_scan no data passed #{Time.now - t0} #{Time.now}")
          @manifest = Manifest.find_by_number_and_service_provider_id(params[:manifest_number], current_user.company.id)
          @pkgs = get_package_details(@manifest, params[:action], current_user.facility_id).try(:flatten).try(:compact) if @manifest.present? && params[:package_label].blank? && !@manifest.manifest_lrs.all?(&:unloaded?)
          @unloading_facility = get_load_unload_facility(params[:action], params[:package_label], @manifest) if params[:package_label].present?
          if @manifest.blank? || current_user.get_arriving_manifest(@manifest.number, {only_parcel: false}).blank?
            @message = params[:manifest_number] + ": Invalid Trip"
            @manifest = nil
          elsif @pkgs.blank? && params[:package_label].blank?
            @message = params[:manifest_number] + ": No packages to unload from this trip!"
          elsif @manifest.manifest_lrs.all?(&:unloaded?)
            @message = params[:manifest_number] + ": All lrs of this manifest already unloaded!"
          elsif ManifestLr::UNLOADABLE_STATUS.any? {|x| @manifest.manifest_lrs.map(&:status).include?(x)} ? false : (!@manifest.can_be_unloaded?(current_user.facilities.map(&:id)) && !@manifest.can_be_closed?(current_user.facilities.map(&:id)))
            @message = params[:manifest_number] + ": Nothing to unload!" if params[:package_label].present?
          elsif @manifest.lrs.detect{|lr| lr.display_package_items.present? && lr.display_package_items.size != lr.number_of_packages}
            @message = params[:manifest_number] + ": Lr# #{@manifest.lrs.select{|lr| lr.display_package_items.present? && lr.display_package_items.size != lr.number_of_package_labels}.map(&:number).join(', ')} label creation incomplete"
          elsif params[:package_label].present?
            if !@manifest.package_unloaded?(params[:package_label].strip)
              unloaded_at_facility = @unloading_facility # TODO: this should be a user input
              unless @manifest.unload_package(params[:package_label].strip, unloaded_at_facility, current_user,true)
                @message = params[:package_label].strip + ": Package invalid"
              end
            else
              @message = params[:package_label].strip + ": Package already unloaded"
            end
          end
        end
        Rails.logger.info("########## HHT: unload_trailer_by_package_scan total #{Time.now - t0} #{Time.now}")
        render json: { pkgs: @pkgs.presence || '', message: @message.presence || '', manifest_number: @manifest.try(:number).presence || '', vehicle_number: @manifest.try(:vehicle_number).presence || '' }
      end
    end

    def get_procurement_info
      procurement_request = @lr.get_or_build_procurement(current_user) if @lr && @lr.valid_for_manifest(params[:lr][:manifest_id])
      render json: [extract_procurement_data(procurement_request)]
    end

    def validate_manifest_for_secondary
      manifest = current_user.get_originating_manifest(params[:lr][:manifest_no], {only_parcel: true})
      render json: [extract_manifest_data(manifest)]
    end

    def validate_manifest_for_loading
      manifest = current_user.get_originating_manifest(params[:lr][:manifest_no], {only_parcel: false})
      render json: [extract_manifest_data(manifest)]
    end

    def validate_manifest_for_unloading
      manifest = current_user.get_arriving_manifest(params[:lr][:manifest_no], {only_parcel: false})
      render json: [extract_manifest_data(manifest)]
    end

    def validate_unload_trailer
      id = @lr.id if @lr && @lr.valid_for_trailer_unload(params[:lr][:manifest_id])
      render json: [{id: id}]
    end

    def validate_load_trailer
      id = @lr.id if @lr && @lr.valid_for_trailer_load(params[:lr][:manifest_id])
      render json: [{id: id}]
    end

    def new_manifest_lr
      @manifest = current_company.manifests.find(params[:manifest_id])
      if @manifest.present? && @manifest.allow_lr_creation?
        @lr = @manifest.build_consignment_for_static_route
        init_lr_for_input("new_manifest_lr")
      else
        flash[:error] = "Please choose a valid manifest"
        redirect_to mobile_manage_trip_index_path
      end
    end

    def create_manifest_lr
      @manifest = current_company.manifests.find(params[:manifest_id])
      if @manifest.present? && @manifest.allow_lr_creation?
        companies = [params[:lr][:consignor_company_id], params[:lr][:consignee_company_id]].compact.uniq.presence
        product = Product.where(:active => true, :shipper_id => companies).where("allowable_excursion_id is not null").first
        product = Product.where(:active => true, :shipper_id => companies).first if product.blank?
        @lr = current_company.lrs.build(params[:lr])
        @lr.lr_contents.build(product_name: product.name, units: params[:units].sum.to_i,length: product.length, width: product.width, height: product.height, 
                              unit_type: product.unit_type, product_id: product.id, uom: product.uom)
        if Lr.transaction { @lr.set_and_save && @manifest.add_lrs([@lr.id], @lr.consignor_address_id) }
          flash[:notice] = 'Successfully created consignment.'
          redirect_to mobile_manage_trip_path(:manifest_id => @manifest.id)
        else
          flash[:error] = "Please enter valid Details"
          redirect_to mobile_manage_trip_path(:manifest_id => @manifest.id)
        end
      else
        flash[:error] = "Please choose a valid manifest"
        redirect_to mobile_manage_trip_index_path
      end
    end

    def manifest_lrs_record_delivery
      @lr = Lr.where(id: params[:lr_id]).last if params[:lr_id].present?
      @manifest = Manifest.where(id: params[:manifest_id]).last if params[:manifest_id].present?
      if @lr.present? && @manifest.present?
        init_lr_for_input("manifest_lrs_record_delivery")
      elsif @manifest.present?
        flash[:error] = "Please select valid Consignment"
        redirect_to mobile_manage_trip_path(:manifest_id => @manifest.id)
      else
        flash[:error] = "Please choose a valid Manifest"
        redirect_to mobile_manage_trip_index_path
      end
    end

    def manifest_lrs_update_delivery
      @manifest = Manifest.where(id: params[:manifest_id]).last if params[:manifest_id].present?
      @lr = Lr.where(id: params[:lr_id]).last if params[:lr_id].present?
      if params[:lr].present? && @lr.present? && @manifest.present?
        if params[:lr][:delivered_to_contact_name].blank? || (@lr.temperature_controlled? && params[:lr][:temperature].blank?)
          flash[:error] = "Please enter proper Details"
          redirect_to mobile_manifest_lrs_record_delivery_path(manifest_id: @manifest.id, lr_id: params[:lr_id])
        else
          @lr.contents.each_with_index do |content, index|
            unit_delivered = params[:lr][:lr_contents_attributes]["#{index}"][:units_delivered].to_i
            units = content.units
            params[:lr][:lr_contents_attributes]["#{index}"] = params[:lr][:lr_contents_attributes]["#{index}"].merge({"units" => "#{units}", "units_damaged"=>"#{units - unit_delivered}"})
          end
          params[:lr] = params[:lr].merge({"is_pod_copy_received"=>"false", "delivery_notes"=>"Hand Held Delivery", "delivered_at"=>"#{Time.now}", "current_user_id"=>"#{current_user.id}"})
          if @lr.record_pod_and_update_with_error_handling(params[:lr])
            flash[:notice] = "Successfully recorded Delivery."
            redirect_to @manifest.added_lrs.count > 1 ? mobile_manage_trip_delivery_lrs_path(manifest_id: @manifest.id) : mobile_manage_trip_path(:manifest_id => @manifest.id)
          else
            flash[:notice] = "Can't recorded Delivery."
            redirect_to mobile_manage_trip_path(manifest_id: @manifest.id)
          end
        end
      else
        flash[:error] = "Please select Valid Consignment"
        redirect_to mobile_manage_trip_path(:manifest_id => @manifest.id)
      end
    end

    protected

    def set_lr
      lr_hash = params[:lr]  if params[:lr].present?
      number = lr_hash[:number] if lr_hash.present?
      @lr = current_user.find_deliverable_consignment_by_number(number) if number.present?
      unless @lr.nil? 
        @lr.delivery_attempt_status = lr_hash[:delivery_attempt_status]
      end
    end

    def set_lr_from_scan 
      number = params[:barcode]  if params[:barcode].present?
      if number.present?
        @lr = current_user.find_deliverable_consignment_by_number(number)
        if @lr.blank?
          flash[:notice] = "Respective LR not found, could not record delivery."
          redirect_to mobile_dashboard_path
        end
      else
        set_lr 
      end

    end

    def set_manifest
      lr_hash = params[:lr]  if params[:lr].present?
      @manifest_no = lr_hash[:manifest_no] if lr_hash.present?
      @manifest_id = lr_hash[:manifest_id] if lr_hash.present?
      @manifest = current_company.manifests.where(id: @manifest_id).first if @manifest_id
    end

    def init_lr_for_input(action_view)
      if @lr.nil?
        @lr = Lr.new 
      end
      render  :action => action_view
    end

    def is_event_already_recorded?(event_type,event_location)
      old_events = @lr.events.select{|event| event.event_type == event_type && event.event_location = event_location }
      old_event = (old_events.size > 0 ?  old_events[0] : nil)
      return !old_event.nil? 
    end


    def record_event(event_type,event_location,action_view)
      is_pod_copy_received_event = event_type.eql? Event::POD_COPY_RECEIVED 
      is_event_already_recorded = is_pod_copy_received_event ? false : is_event_already_recorded?(event_type, event_location)
      is_delivery_event = event_type.eql? Event::DELIVERED
      success = false

      message = "LR:" + @lr.number 
      if is_event_already_recorded then 
        message += " is already"
      end
      message += " recorded as " + event_type.humanize
      success_redirect_path = mobile_dashboard_path 
      if is_delivery_event || is_pod_copy_received_event
        success_redirect_path = mobile_attachments_new_path(:attachable_type=>base_model_name(@lr),:attachable_id=>@lr.id, :direct_capture=>true)
      end

      if !is_event_already_recorded  && is_pod_copy_received_event
        success = @lr.record_pod_event!(current_user.try(:facility), current_user.try(:id), Time.current, nil, Event::POD_COPY_RECEIVED, true)
      elsif !is_event_already_recorded  && !is_delivery_event
          event = @lr.events.build
          event.event_type = event_type
          event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name("Lr", event_type).try(:id)
          event.event_location = event_location
          event.reported_by = current_user.name
          event.occurred_at = Time.current
          success = event.save! 
      elsif !is_event_already_recorded && is_delivery_event 
        if @lr.delivered_to_contact_name.blank? then 
          @lr.delivered_to_contact_name = "Customer" 
        end
        if @lr.delivered_at.blank? then 
          @lr.delivered_at = Time.current
        end
        @lr.current_user_id = current_user.id
        @lr.delivery_reported_by = current_user.try(:name)
        @lr.delivered_at_location = current_user.try(:facility).try(:full_name)
        attrs = params[:lr].clone
        attrs.delete(:number)
        success =  attrs.present? ? @lr.record_pod_and_update_with_error_handling(attrs) : @lr.record_pod_and_update_with_error_handling
      elsif is_event_already_recorded && !is_delivery_event
        success = false
      else 
        success = true;
      end
      if success 
        handle_success(message , success_redirect_path)
      else 
        handle_error(message, action_view)
      end
    end

    def handle_error(message, action_view)
      flash.now[:error] = message
      @lr=nil  #Reset lr number
      init_lr_for_input(action_view)
    end

    def handle_success(message,redirect_path)
      flash[:success] = message
      redirect_back_or_default(redirect_path)
    end

    def extract_procurement_data(pr)
      Hash.new.tap do |data|
        if pr.present?
          data[:id] = pr.requestable_id
          data[:is_booked] = pr.is_booked
          if pr.is_booked?
            responses = [pr.booked_response]
            data[:secondary_lr_number] = pr.transport_order.try(:number)
          else
            responses = pr.responses
          end
          data[:responses] = extract_response_data(responses)
        end
      end
    end

    def extract_response_data(responses)
      Array.new.tap do |arr|
        responses.compact.each do |res|
          arr <<  Hash.new.tap do |hash|
                    hash[:service_provider_id] = res.service_provider_id
                    hash[:service_provider_name] = res.service_provider.try(:name)
                  end
        end
      end
    end

    def extract_manifest_data(manifest)
      Hash.new.tap do |data|
        data[:manifest_id] = manifest.try(:id)
        data[:manifest_no] = manifest.try(:number)
      end
    end

    def receipt_or_delivery(consignment)
      consignment.receipt?(current_user) ? 'receipt' : 'delivery'
    end

  end
end
