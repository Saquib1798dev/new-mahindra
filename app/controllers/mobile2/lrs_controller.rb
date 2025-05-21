class Mobile2::LrsController < Mobile2::Mobile2Controller
  layout 'mobile2'
  before_action :set_lr, except: [:deps_lr_images, :deps_lr_packages, :remove_deps_packages, :entry_form,:entry, :scan_record_pickup, :scan_update_pickup]
  before_action :get_manifest, only: [:new_additional_lr, :create_additional_lr, :record_pickup, :update_pickup, :update_pickup_attempt]
  before_action :only => [:entry, :attempt, :deliver]  {|c| c.authorize_filter([:record_delivery_on_handheld])}
  before_action :only => [:get_pod_attached_lr]  {|c| c.authorize_filter([:other_documents_upload_for_mobile2])}
  before_action :only => [:mobile_print] {|c| c.authorize_filter(:generate_lr_print) }
  before_action :get_chargeable, only: [:record_payment, :update_payment, :show_payment]
  before_action :only => [:record_payment, :update_payment, :show_payment] {|c| c.authorize_filter([:manage_payments, :manage_receipts, :record_payments, :record_receipts, :edit_lr_charges, :edit_charges_for_prepaid_or_to_pay]) }

  def entry_form
  end

  def entry
    params[:id].present? ? number = params[:id] : number = params[:lr][:number]
    # number = params[:id]  if params[:id].present?
    # number = params[:lr][:number]  if params[:lr][:number].present?
    if params[:manifest_id].present? && params[:id].present?
      @manifest = Manifest.find_by_id(params[:manifest_id])
      @lr = @manifest.lrs.find_by_id(params[:id]) if @manifest.present?
    elsif number.present?
      @lr = current_user.find_deliverable_consignment_by_number(number)
      message = validate_lr(number, @lr)
      if message.present?
        flash[:warning] = message
        render 'entry_form'
      else
        render 'entry'
        # do nothing
      end
    end
  end

  def consignment_lookup_form
    
  end

  def consignment_lookup
    number = params[:lr][:number]
    @lrs = current_user.search_consignment_by_number(number)
    @searched_data = @lrs.present? ?  @lrs :  current_user.search_package_items_by_label(number)
    if @searched_data.count == 1
      redirect_to action: 'consignment_record', id: @searched_data.first.id, class: @searched_data.first.class.name
    else
      if @searched_data.empty?
        flash[:warning]="record not found"
      end
      render 'consignment_lookup_form'
    end
  end

  def consignment_record
    @searched_record = params[:class].constantize.find(params[:id])
  end

  def master_pack_box
    @lr = Lr.find(params[:lr_id]) if params[:lr_id].present?
    @master_package_label_count = @lr.package_items.pluck(:master_package_label).compact if @lr.present? && params[:master_pack_label].present?
    @package_item = PackageItem.find(params[:last_scanned_pacakge]) if params[:last_scanned_pacakge].presence
  end

  def create_master_box_for_items
    company = current_user.company
    if params[:lr_number].present?
      lr = company.lrs.find_by_number(params[:lr_number]) || company.outgoing_lrs.find_by_number(params[:lr_number]) || company.find_deliverable_consignment_by_number(params[:lr_number])
    elsif params[:lr_id].present?
      lr = company.lrs.find_by_id(params[:lr_id]) || company.outgoing_lrs.find_by_id(params[:lr_id]) || company.find_deliverable_consignment_by_id(params[:lr_id])
    end

    if lr.presence
      lr_id       = lr.try(:id)
      master_lr   = lr.outsourced_lr? ? lr.outsourced_from_lr : lr
      pkg_items   =  master_lr.package_items
      lr_contents = master_lr.outsourced_lr? ? master_lr.outsourced_from_lr.lr_contents : master_lr.lr_contents
      validate_package_item_count = ((lr_contents.map(&:no_of_packages).sum) == master_lr.package_items.count) if master_lr.present?
      check_lr_status   = Lr::SHIPMENT_SUMMARY_REPORT_STATUSES.include? master_lr.state if master_lr.present?
    end

    if master_lr.present? && params[:master_pack_label].present? && params[:package_item].present?

      master_pack_box, message  = validate_master_pack_label(master_lr, params[:master_pack_label])
      package_item, message   = update_package_item_with_master_pack_label(master_lr, params[:master_pack_label], params[:package_item])
      total_packages, pending_packages, scanned_packages = scan_count_of_package_item(master_lr)
      
      if (total_packages == scanned_packages) && scanned_packages!=0
        message = "All packages scanned"
        options   = {action: 'master_pack_box', message: message}
      else
        options = { action: 'master_pack_box',
                    lr_id: lr_id,
                    master_pack_label: params[:master_pack_label],
                    master_pack_box: master_pack_box,
                    last_scanned_pacakge: package_item.try(:id),
                    total_packages: total_packages,
                    scanned_packages: scanned_packages,
                    pending_packages: pending_packages,
                    message: message}
      end
    elsif master_lr.present? && params[:master_pack_label].present?
      master_pack_box, message  = validate_master_pack_label(master_lr, params[:master_pack_label])

      total_packages, pending_packages, scanned_packages = scan_count_of_package_item(master_lr)

      options = { action: 'master_pack_box',
                  lr_id: lr_id,
                  master_pack_label: params[:master_pack_label],
                  master_pack_box: master_pack_box,
                  last_scanned_pacakge: package_item.try(:id),
                  total_packages: total_packages,
                  scanned_packages: scanned_packages,
                  pending_packages: pending_packages,
                  message: message}
    elsif master_lr.present?
      if check_lr_status && pkg_items.present? && ((lr_contents.map(&:units).sum) == master_lr.package_items.pluck(:master_package_label).compact.count)
        message = "Consignment already scanned"
        options = { action: 'master_pack_box', message: message}
      elsif check_lr_status && pkg_items.blank?
        message = "No package labels found"
        options = { action: 'master_pack_box', message: message}
      elsif check_lr_status && pkg_items.present? && !validate_package_item_count
        message = "Package labels are created partially"
        options = { action: 'master_pack_box', message: message}
      elsif !check_lr_status
        if lr.outsourced_lr?
          message = "Cannot assign master pack labels"
        else
          message = "Consignment closed/delivered"
        end
        options = { action: 'master_pack_box', message: message}
      else
        options = { action: 'master_pack_box', lr_id: lr_id }
      end
    else
      message = "Consignment not found"
      options = {action: 'master_pack_box', message: message}
    end

    redirect_to options 
  end

  def validate_master_pack_label(master_lr, master_pack_label)
    package_labels = PackageItem.where(master_package_label: master_pack_label)
    master_pack_box =  package_labels.present? ? !(package_labels.pluck(:lr_id).include? master_lr.id) : false
    if master_pack_box
      message = "This master box label already used, please use different label"
    end
    return master_pack_box, message
  end

  def update_package_item_with_master_pack_label(master_lr, master_pack_label, label)
    package_label = master_lr.package_items
    package_label = package_label.where(label: label).try(:first)
    if package_label.present?
      if package_label.master_package_label.present?
        message = "package item already scanned"
      else
        package_label.update_attributes!(master_package_label: master_pack_label)
      end
    else
      message = "package item not found"
    end
    return package_label, message
  end

  def scan_count_of_package_item(master_lr)
    _package_items = master_lr.reload.display_package_items
    total_packages   = _package_items.size
    scanned_packages = _package_items.select{ |l| l.master_package_label.present? }.size
    pending_packages = (_package_items.size - scanned_packages)
    return total_packages, pending_packages, scanned_packages
  end

  #record location actions
  def record_location_lr_entry
  end

  def check_lr_record_location
    @lr = current_user.find_consignment_by_number(params[:lr_number])
    if @lr.present? && !@lr.closed?
      if @lr.last_active_manifest.blank?
        render 'check_lr_record_location'
      else
        flash[:warning] = "Consignment is a part of Trip"
        redirect_to record_location_lr_entry_mobile2_lrs_path
      end
    else
      flash[:warning] = "#{params[:lr_number]} is Invalid"
      redirect_to record_location_lr_entry_mobile2_lrs_path
    end
  end

  def record_location_update
    if @lr.present? && !@lr.closed? && @lr.last_active_manifest.blank?
      unloaded_at_facility = Facility.find(params['lr']['unloaded_at_facility_id'])
      unload_time = Time.zone.parse(params['lr']['unload_date_and_time'])
      begin
        @lr.record_location_for_lr(unloaded_at_facility, current_user, unload_time)
        flash[:success] = "Successfully location recorded"
        redirect_to record_location_lr_entry_mobile2_lrs_path
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        render 'check_lr_record_location'
      end
    else
      flash[:error] = "#{@lr.try(:number)} is Invalid/Consignment is a part of Trip"
      redirect_to record_location_lr_entry_mobile2_lrs_path
    end
  end

  #package label actions
  def package_label_lr_entry
  end

  def package_label_display
    @lr = current_user.find_consignment_by_number(params[:lr_number]).try(:master_lr)
    if @lr.present? && !@lr.closed?
      if @lr.display_package_items.size != @lr.number_of_package_labels
        @rem_lr_contents_unit_wise = @lr.display_lr_contents.map{|lc| (lc.no_of_packages - lc.package_items.size).times.map{|i|lc}}.flatten
        @package_item = @rem_lr_contents_unit_wise.first.package_items.new if @rem_lr_contents_unit_wise.present?
        render 'package_label_display'
      else
        flash[:warning] = "Labels are already Assigned"
        redirect_to package_label_lr_entry_mobile2_lrs_path
      end
    else
      flash[:warning] = "#{params[:lr_number]} is Invalid Lr Number"
      redirect_to package_label_lr_entry_mobile2_lrs_path
    end
  end

  def package_label_update
    result = JSON.parse(params[:scanned_data]) if params[:scanned_data].present?
    if result.present?
      lr_id = result.last['lr_id'].to_i
      @lr = Lr.find_by_id(lr_id)
      if @lr.present? && !@lr.closed?
        package_error = {}
        result.each do |package_item|
          package_item.delete('pending_label_unit') if package_item['pending_label_unit'].present?
          package_item_attrs = package_item
          if (@lr.display_package_items.size != @lr.number_of_package_labels)
            package_item_attrs.delete('lr_id') if package_item_attrs.present?
            @package_item = @lr.package_items.new(package_item_attrs) if package_item_attrs.present?
            package_error[package_item_attrs['label']] = @package_item.try(:errors).try(:full_messages).try(:safe_join_for_html) unless @package_item.present? && @package_item.save
          end
        end
        e_msg = ""
        package_error.keys.group_by{|k,v| package_error[k]}.map{|k,v| e_msg+="#{k} : #{v} "} if package_error.present?
        flash[:warning] = e_msg if package_error.present?
        flash[:success] = "Labels are created Successfully" if !package_error.present?
        @lr = Lr.find(@lr)
        flash.keep
        render json: true
      end
    else
      render json: false
    end
  end

  def scan_record_pickup
    params[:number] = params[:id]
    @manifest = Manifest.find_by_id(params[:manifest_id])
  end

  def scan_update_pickup
    @manifest = Manifest.find_by_id(params[:manifest_id])
    query = @manifest.present? ? @manifest.added_lrs : current_company.lrs
    @lr = query.where(state: Lr::CREATED).find_by_number(params[:lr][:number])
    @lr = Lr.fetch_by_package_label(params[:lr][:number], @manifest.service_provider_id) if @lr.blank?
    attrs = {lat: params[:lr][:lat], lng: params[:lr][:lng], description: "Mobile Scan Picked", pickedup_through: params[:lr][:pickedup_through].presence || 'Mobile2App'}
    if @lr.present? &&  @lr.record_pickup_and_save(current_user, attrs)
      flash[:success] = "Successfully recorded pickup for Lr# #{@lr.number}"
    else
      flash[:warning] = "Unable to Record Pickup for Lr# #{@lr.try(:number).presence || params[:lr][:number]}"
    end
    render 'scan_record_pickup'
  end

  def record_pickup
    @lr_contents = @lr.display_lr_contents
  end

  def update_pickup
    attrs = {lat: params[:lr][:lat], lng: params[:lr][:lng], description: (params[:lr][:notes] + " by Mobile" )}
    attrs[:lr_contents_attributes] = params[:lr][:lr_contents_attributes] if params[:lr][:lr_contents_attributes].present?
    attrs[:pickedup_through] = params[:lr][:pickedup_through].presence || 'Mobile2App'
    if @lr.draft?
      [:number, :consignment_invoice_attributes, :weight, :weight_measure, :volume, :volume_measure, :consignee_pin, :consignee_company_name, :consignee_name,
                                                  :consignee_address_id, :consignee_state, :consignee_city, :consignee_company_id,
                                                  :consignee_address_line1, :consignee_address_line2].each do |_met|
        attrs[_met] = params[:lr][_met] if params[:lr][_met].present?
      end
      if params[:lr][:should_generate_lr_number].present? && params[:lr][:should_generate_lr_number]
        attrs[:should_generate_lr_number] = true
        attrs[:draft_lr] = false
      end
      if params[:lr][:consignment_invoice_attributes].present?
        params[:lr][:consignment_invoice_attributes].each do |k,v|
          params[:lr][:consignment_invoice_attributes].delete(k) if v[:id].present?
        end
      end
    end
    begin
      Lr.transaction do
        @lr.consignment_invoice.destroy_all
        if @lr.record_pickup_and_save(current_user, attrs)
          flash[:success] = "Successfully recorded pickup for Lr# #{@lr.number}"
          redirect_to params[:return_url].present? ? params[:return_url] : @manifest.present? ? lrs_list_mobile2_manifest_path(@manifest) : lr_details_mobile2_manifest_path(@manifest, lr: @lr)
        else
          flash[:warning] = "Unable to Record Pickup"
          render action: 'record_pickup'
        end
      end
    rescue Exception => e
      @lr.consignment_invoice = []
      flash[:warning] = "#{e.message}, Unable to Record Pickup"
      if params[:lr][:consignment_invoice_attributes].present?
      params[:lr][:consignment_invoice_attributes].each do |k,v|
        @lr.consignment_invoice.build(v)
      end
    end
      render action: 'record_pickup'
    end
  end

  def update_pickup_attempt
    attrs = {attempt_at: Time.now, reason: params[:lr][:reason], lat: params[:lr][:lat], lng: params[:lr][:lng], description: (params[:lr][:notes] + " by Mobile")}
    if @manifest.present? 
      if @manifest.record_pickup_attempt([@lr], @lr.consignor_address, current_user, false, {@lr.id => attrs}, Time.now, false)
        flash[:success] = "Successfully Pickup Attempted for Lr# #{@lr.number}"
        redirect_to params[:return_url].presence || lrs_list_mobile2_manifest_path(@manifest)
      else
        flash[:warning] = "Unable to Pickup Attempt for Lr# #{@lr.try(:number)}"
        render 'record_pickup'
      end
    elsif @lr.present?
      if @lr.record_pickup_attempt(current_user, attrs)
        flash[:success] = "Successfully Pickup Attempted for Lr# #{@lr.number}"
        lr_details_mobile2_manifest_path(@manifest, lr: @lr)
      else
        flash[:warning] = "Unable to Pickup Attempt for Lr# #{@lr.try(:number)}"
        render 'record_pickup'
      end
    else
      flash[:warning] = "Unable to Pickup Attempt for Lr# #{@lr.try(:number)}"
      render 'record_pickup'
    end
  end

  def attempt
  end

  def deliver
    @labels = params[:scanned_labels].presence || false
    @lr.build_cod_payment if @lr.is_cod?
    @payment_modes   = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Receipt", nil, true)
  end

  def update_attempt
    consignment = @current_user.find_deliverable_consignment_by_id(params[:id])
    unless validate_for_delivery(consignment)
      flash[:warning] = "Delivery cannot be recorded for consignment #{consignment.number}"
      render 'attempt'
    else
      consignment.record_delivery(delivery_attempt_attrs(params[:lr])) if !consignment.delivered?        
      manifest_lr = consignment.manifest_lrs.find_by_manifest_id(consignment.manifests.select(&:delivery?).last)
      manifest_lr.update_attributes!(delivery_attempted: true, delivery_attempt_reason_code_id: delivery_attempt_attrs(params[:lr])["delivery_attempt_reason_code_id"].to_i) if manifest_lr.present?
      flash[:success] = "Delivery for LR #{consignment.number} is attempted"
      @manifest = Manifest.find_by_id(params[:manifest_id])
      @payment_modes   = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Receipt", nil, true)
      redirect_to @manifest.present? ? lrs_list_mobile2_manifest_path(@manifest) : entry_form_mobile2_lrs_path
    end
  end

  def update_deliver
    consignment = @current_user.find_deliverable_consignment_by_id(params[:id])
    if !validate_for_delivery(consignment) 
      flash[:warning] = "Delivery cannot be recorded for consignment #{consignment.number}"
      render 'deliver'  
    elsif params[:lr][:delivered_to_contact_phone_number].present? && !TranstechHelper.valid_for_country?(params[:lr][:delivered_to_contact_phone_number],params[:lr][:delivered_to_country_code])
      flash[:error] = "Please enter the valid phone number to deliver #{consignment.number}"
      render 'deliver'               
    else
      # consignment.record_delivery(delivery_attrs(params[:lr], consignment))
      begin
        Lr.transaction do
          attrs = delivery_attrs(params[:lr].to_h.remove(:document_type, :document), consignment, params["scanned_labels"])
          consignment.record_delivery(attrs)
          if params[:images].present?
            params[:lr][:document] = parse_image_data(params[:images].first)
            attach = params[:lr].slice(:document_type, :document)
            consignment.attachments.create!(document: attach[:document], document_type: attach[:document_type])
            if params[:signature].present?
              consignment.attachments.create!(document: parse_image_data(params[:signature]), document_type: params[:lr][:sig_document_type])              
            end
            consignment = consignment.outsourced_from_lr_id.present? ? consignment.outsourced_from_lr : consignment

            consignment.record_pod_event!(consignment.consignee_address, current_user.id, attrs["delivered_at"] + 10.seconds, "EPOD copy received ",Event::EPOD_COPY_RECEIVED,true)
          end   
          flash[:success] = "Lr #{consignment.number} is delivered successfully"
        end
      rescue Exception => e
        flash[:error] = "Lr #{consignment.number} cannot be deliverd. #{e.message}"
      end
      @payment_modes   = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Receipt", nil, true)
      @manifest = Manifest.find_by_id(params[:manifest_id])
      redirect_to @manifest.present? ? lrs_list_mobile2_manifest_path(@manifest) : entry_form_mobile2_lrs_path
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
        elsif @manifest.lrs.detect{|lr| lr.display_package_items.present? && lr.display_package_items.size != lr.number_of_package_labels}
          @message = params[:manifest_number] + ": Lr# #{@manifest.lrs.select{|lr| lr.display_package_items.present? && lr.display_package_items.size != lr.number_of_package_labels}.map(&:number).join(', ')} label creation incomplete"
        elsif params[:package_label].blank? && @pkgs.blank?
          @message = params[:manifest_number] + ": No packages to load on this trip!"
        elsif params[:package_label].present?
          if !@manifest.package_loaded?(params[:package_label].strip)
            loaded_at_facility = @loading_facility # TODO: this should be a user input
            unless @manifest.load_package(params[:package_label].strip, loaded_at_facility, current_user)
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
      manifest.manifest_lrs.reject(&:marked_as_direct_delivery?).each do |manifest_lr|
        if (manifest.dispatched? || manifest.is_first_mile_or_last_mile_trip?) && current_user.facility.can_record_deps_incidents && acn == "unload_trailer_by_package_scan" && !manifest.check_user_access(a, manifest_lr, @acn)
           current_stop = manifest.get_planned_stop_by_facility_id(a)
           previous_stops_facility_ids = PlannedStop.previous_stop(current_stop&.id, manifest.id).map(&:facility_id)
           _exit_facility_id = manifest_lr.unloaded? && manifest_lr.unloaded_at_facility_id || manifest_lr.sub_manifest&.exit_facility_id
           @pkgs << manifest_lr.lr.future_stop_pkgs(@acn, manifest, f_id) unless (previous_stops_facility_ids.include? _exit_facility_id)
        end
        @pkgs << manifest_lr.lr.pkg_labels(@acn, manifest, f_id) if manifest.check_user_access(a, manifest_lr, @acn) 
      end
    end
    return @pkgs
  end

  def unload_trailer_by_package_scan
    t0 = Time.now
    if request.post? && params[:manifest_number].present?
      @manifest = Manifest.find_by_number_and_service_provider_id(params[:manifest_number], current_user.company.id)
      if @manifest.present? && @manifest.check_gate_check_out_is_pending(current_user.facility_id)
        @message = "Gate Check Out pending in #{@manifest.vehicle_available_at_facility_name}"
      elsif @manifest.present? && @manifest.gate_check_in_required?(current_user) && @manifest.gate_check_in_not_recorded?
        @message = "Gate Check In Not Recorded."
      elsif params['data'].present? && params['murl'].present?
        Rails.logger.info("########## HHT: unload_trailer_by_package_scan data passed #{Time.now - t0} #{Time.now}")
        @manifest = Manifest.find_by_number_and_service_provider_id(params[:manifest_number], current_user.company.id)
        #assess_load_unload_package(params['data'], params['murl'])
        @manifest.unload_packages_by_scan(JSON.parse(params['data']), current_user)
      elsif @manifest.present? && !@manifest.closed? && (current_user.has_privilege?(:verify_deps) || current_user.has_privilege?(:verify_deps_while_scanning)) && @manifest.is_scan_complete? && @manifest.manifest_deps_packages.present?
          js_redirect_to confirm_deps_mobile2_lrs_path(manifest_id: @manifest.id)
      else
        Rails.logger.info("########## HHT: unload_trailer_by_package_scan no data passed #{Time.now - t0} #{Time.now}")
        @manifest = Manifest.find_by_number_and_service_provider_id(params[:manifest_number], current_user.company.id)
        can_find_pkgs = @manifest.present? && @manifest.manifest_lrs.all?(&:added?) ? @manifest.dispatched? : true
        if current_user.facility.can_record_deps_incidents
           @pkgs = get_package_details(@manifest, params[:action], current_user.facility_id).try(:flatten).try(:compact) if @manifest.present? && params[:package_label].blank? && can_find_pkgs
        else
          @pkgs = get_package_details(@manifest, params[:action], current_user.facility_id).try(:flatten).try(:compact) if @manifest.present? && params[:package_label].blank? && can_find_pkgs
        end
        @unloading_facility = get_load_unload_facility(params[:action], params[:package_label], @manifest) if params[:package_label].present?
        if @manifest.blank? || current_user.get_arriving_manifest(@manifest.number, {only_parcel: false}).blank?
          @message = params[:manifest_number] + ": Invalid Trip"
          @manifest = nil
        elsif @manifest.present? && !@manifest.closed? && (!current_user.has_privilege?(:verify_deps) || !current_user.has_privilege?(:verify_deps_while_scanning)) && @manifest.is_scan_complete? && @manifest.manifest_deps_packages.present?
          @message = params[:manifest_number] + ": Trip Completed! DEPS yet to be Verified."
        elsif @pkgs.blank? && params[:package_label].blank?
          @message = params[:manifest_number] + ": No packages to unload from this trip!"
        elsif @manifest.manifest_lrs.all?(&:unloaded?) && !@manifest.dispatched?
          @message = params[:manifest_number] + ": All lrs of this manifest already unloaded!"
        elsif ManifestLr::UNLOADABLE_STATUS.any? {|x| @manifest.manifest_lrs.map(&:status).include?(x)} ? false : (!@manifest.can_be_unloaded?(current_user.facilities.map(&:id)) && !@manifest.can_be_closed?(current_user.facilities.map(&:id)))
          @message = params[:manifest_number] + ": Nothing to unload!" if params[:package_label].present?
        elsif @manifest.lrs.detect{|lr| lr.display_package_items.present? && lr.display_package_items.size != lr.number_of_package_labels}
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
        return if performed?
        Rails.logger.info("########## HHT: unload_trailer_by_package_scan total #{Time.now - t0} #{Time.now}")
        render json: { pkgs: @pkgs.presence || '', message: @message.presence || '', manifest_number: @manifest.try(:number).presence || '', vehicle_number: @manifest.try(:vehicle_number).presence || '' }

    end
  end

  def confirm_deps
    @manifest = Manifest.find_by_id_and_service_provider_id(params[:manifest_id], current_user.company.id)
    @manifest_deps =  @manifest.manifest_deps_packages.group(['lr_id', 'deps_type']).count
    
    @total_shortage, @total_damaged, @total_excess, @total_images= {}, {}, {}, {}
    @lr_ids = Set[]

    @manifest_deps.each do |lr_id_and_deps_type, count|
       lr_id, deps_type = lr_id_and_deps_type
       @lr_ids.add(lr_id)
       case deps_type
         when DepsIncident::TYPE_SHORTAGE then @total_shortage[lr_id] = count
         when DepsIncident::TYPE_DAMAGED then @total_damaged[lr_id] = count
         when DepsIncident::TYPE_EXCESS then @total_excess[lr_id] = count
       end
       @total_images[lr_id] = @manifest.manifest_lr_deps_images.detect{|a| a.lr_id == lr_id}&.attachments&.count
    end
  end

  def deps_lr_packages
    @manifest = Manifest.find_by_id_and_service_provider_id(params[:manifest], current_user.company.id) if params[:manifest].present?
    @lr = Lr.find_by_id(params[:lr_id])
    @deps_type = params[:deps_type]
    @deps_packages = @manifest.manifest_deps_packages.where(lr_id: params[:lr_id], deps_type: params[:deps_type])
  end

  def deps_lr_images
    @manifest = Manifest.find_by_id_and_service_provider_id(params[:manifest], current_user.company.id) if params[:manifest].present?
    @lr = Lr.find_by_id(params[:lr_id])
    @deps_type = params[:deps_type]
    
    @attachable = @manifest.manifest_lr_deps_images.detect{|i| i.lr_id == @lr&.id}
    if @attachable.present?
      @attachment  = @attachable.attachments.build
    else
      @attachable = @manifest.manifest_lr_deps_images.create!(lr_id: @lr&.id, deps_type: "Shortage")
      @attachment  = @attachable.attachments.build
    end
  end

  def temp_deps_images_create
    @manifest = Manifest.find_by_id_and_service_provider_id(params[:manifest], current_user.company.id) if params[:manifest].present?
    @lr = Lr.find_by_id(params[:lr_id])
    attachable = @manifest.manifest_lr_deps_images.detect{|di| di.lr_id == @lr&.id}
    @deps_type = attachable.deps_type
    
    if attachable.attachments.build(:document => parse_image_data(params[:images].first), :document_type => Attachment::DEPS_DOCUMENT_TYPE).save!
      flash[:success] = "Image Uploaded."
      redirect_to  deps_lr_images_mobile2_lrs_path(lr_id: @lr&.id, manifest: @manifest.id, deps_type: @deps_type)
    else
      flash[:error] = "Sorry, cannot upload image."
      render :action => 'deps_lr_images'
    end
  end

  def temp_deps_image_delete
    
    @manifest = Manifest.find_by_id_and_service_provider_id(params[:manifest], current_user.company.id) if params[:manifest].present?
    @lr = Lr.find_by_id(params[:lr_id])
    @deps_type = params[:deps_type]

    @attachable  = ManifestLrDepsImage.find(params[:attachable_id])
    @attachment = @attachable.attachments.find(params[:id])

    if @attachment.destroy
      flash[:success] = "Image Deleted."
      redirect_to  deps_lr_images_mobile2_lrs_path(lr_id: @lr&.id, manifest: @manifest.id, deps_type: @deps_type)
    else
      flash[:error] = "Image not deleted."
      render :action => 'deps_lr_images'
    end

  end

  def remove_deps_packages
    begin
      @manifest = Manifest.find_by_id_and_service_provider_id(params[:manifest], current_user.company.id) if params[:manifest].present?
      @lr = Lr.find_by_id(params[:lr])
      @deps_type = params[:deps_type]
      @manifest.unload_deps_packages_and_remove_deps(params[:packages], @lr&.id, current_user, @deps_type)
      flash[:success] = "DEPS Package unloaded/removed."
    rescue Exception => e
      flash[:warning] = "Cannot Unload or Remove DEPS - #{e.message}"
    end
    redirect_to confirm_deps_mobile2_lrs_path(manifest_id: @manifest.id)
  end

  def add_load_trailer_by_package_scan
    if params[:manifest_number].present?
      @manifest = Manifest.where(number: params[:manifest_number], service_provider_id: current_user.company.id, status: "active").last
      if @manifest.present? && (@manifest.can_add_lrs?(current_user) || (@manifest.pickup? && @manifest.is_out_for_pickup?)) && !@manifest.is_generic_trip?
        redirect_to update_add_load_trailer_by_package_scan_mobile2_lrs_path(manifest_id: @manifest.id) 
      elsif params[:manifest_number].present?
        flash[:error] = " Enter Valid Trip " 
      end
    end
  end

  def update_add_load_trailer_by_package_scan
    @manifest = Manifest.find_by_id(params[:manifest_id])
    if params[:lr_number].present?
      lr = current_user.find_deliverable_consignment_by_number(params[:lr_number])
      if lr.present? && lr.added_to_manifest?(@manifest.try(:id))  
        if lr.loaded?(@manifest.try(:id))  
          @message = "Package Already Loaded"
        else
          if SidekiqWorker.is_worker_active?(AddAndLoadTrailerByScanWorker)
            Rails.logger.info("manifest---AddAndLoadTrailerByScanWorker---")
            AddAndLoadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              params[:package_label],
              current_user.id,
              params[:lat],
              params[:lng],
              "all",
              "Mobile2App"
            )
          else
            @manifest.send_later(
              :add_and_load_trailer_by_scan,
              lr,
              params[:package_label],
              current_user,
              params[:lat],
              params[:lng],
              "all",
              "Mobile2App"
            )
          end          
          @message = "Successfully Loaded LR"
        end
      elsif lr.present?
        begin
        if !lr.can_be_added_by_scan?(@manifest, current_user) 
          @message = "Can't Add & Load Lr: #{lr.number}"
        elsif @manifest.add_lrs!([lr.id], lr.consignor_address_id)
          if SidekiqWorker.is_worker_active?(AddAndLoadTrailerByScanWorker)
            Rails.logger.info("manifest---AddAndLoadTrailerByScanWorker---")
            AddAndLoadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              params[:package_label],
              current_user.id,
              params[:lat],
              params[:lng],
              "all",
              "Mobile2App"
            )
          else
            @manifest.send_later(
              :add_and_load_trailer_by_scan,
              lr,
              params[:package_label],
              current_user,
              params[:lat],
              params[:lng],
              "all",
              "Mobile2App"
            )
          end
          @message = "Successfully Loaded LR"
        else
          @message = "LR Loading Failed"
        end
        rescue Exception => e
          @message = e.message.presence || "LR Loading Failed"
        end
      elsif params[:lr_number].present?
        @message = "Couldn't find Lr"
      end
    elsif params[:package_label].present?
      lr = Lr.fetch_by_package_label(params[:package_label], @manifest.service_provider_id, false)
      if lr.present? && lr.added_to_manifest?(@manifest.try(:id))
        if @manifest.package_loaded?(params[:package_label])
          @message = "Package Already Loaded"
        else
          if SidekiqWorker.is_worker_active?(AddAndLoadTrailerByScanWorker)
            AddAndLoadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              params[:package_label],
              current_user.id,
              params[:lat],
              params[:lng],
              nil,
              "Mobile2App"
            )
          else
            @manifest.send_later(
              :add_and_load_trailer_by_scan,
              lr,
              params[:package_label],
              current_user,
              params[:lat],
              params[:lng],
              nil,
              "Mobile2App"
            )
          end
          @message = "Successfully Loaded Package"
        end
      elsif lr.present?
        begin
        if !lr.can_be_added_by_scan?(@manifest, current_user)
          @message = "Can't Load Package of Lr: #{lr.number}"
        elsif @manifest.add_lrs!([lr.id], lr.consignor_address_id)
          if SidekiqWorker.is_worker_active?(AddAndLoadTrailerByScanWorker)
            AddAndLoadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              params[:package_label],
              current_user.id,
              params[:lat],
              params[:lng],
              nil,
              "Mobile2App"
            )
          else
            @manifest.send_later(
              :add_and_load_trailer_by_scan,
              lr,
              params[:package_label],
              current_user,
              params[:lat],
              params[:lng],
              nil,
              "Mobile2App"
            )
          end
          @message = "Successfully Loaded Package"
        else
          @message = "Package Loading Failed"
        end
        rescue Exception => e
          @message = e.message.presence || "Package Loading Failed"
        end
      elsif params[:package_label].present?
        @message = "Couldn't find Package"
      end
    end
    if params["from_ajax"].to_s == "true"
      if params[:new_lrs].to_s == "true" && params["only_packages"].to_s == "false"
        @all_lrs = @manifest.reload.lrs.map{ |lr| {:_id => lr.try(:number),:lr_number => lr.try(:number), :status => lr.loaded?(@manifest.id), :scanned =>  nil, manifest: @manifest.id, :destination_code => lr.try(:delivery_branch_code)}}.flatten
      else params[:new_lrs].to_s == "true" && params["only_packages"].to_s == "true"
        @all_pkgs = @manifest.reload.lrs.map{ |lr| lr.display_package_items.map{|_pi| {:_id => _pi.label,:lr_number => lr.try(:number), :status => @manifest.package_loaded?(_pi.label), :scanned =>  nil, manifest: @manifest.id, :destination_code => lr.try(:delivery_branch_code)}}}.flatten
      end
      render json: {manifest_id: @manifest.id, all_pkgs: @all_pkgs.presence || [], all_lrs: @all_lrs.presence || [], package_label: params[:package_label], lr_number: lr.try(:number), lrs_count: @manifest.lr_count, message: @message}
    else
      @all_lrs = @manifest.reload.lrs.map{ |lr| {:_id => lr.try(:number),:lr_number => lr.try(:number), :status => lr.loaded?(@manifest.id), :scanned =>  nil, manifest: @manifest.id, :destination_code => lr.try(:delivery_branch_code)}}.flatten
      @all_pkgs = @manifest.lrs.map{ |lr| lr.display_package_items.map{|_pi| {:_id => _pi.label,:lr_number => lr.try(:number), :status => @manifest.package_loaded?(_pi.label), :scanned =>  nil, manifest: @manifest.id, :destination_code => lr.try(:delivery_branch_code)}}}.flatten
      render "update_add_load_trailer_by_package_scan", manifest_id: @manifest.id
    end
  end

  def add_unload_trailer_by_package_scan
    if params[:manifest_number].present?
      @manifest = Manifest.where(number: params[:manifest_number], service_provider_id: current_user.company.id, status: ["active","completed"]).last
      if @manifest.present? && @manifest.can_add_lrs?(current_user, "unload") && !@manifest.is_generic_trip?
        if @manifest.gate_check_in_required?(current_user) && @manifest.gate_check_in_not_recorded?
          flash[:warning] = "Gate Check In Not Recorded."
        else
          redirect_to update_add_unload_trailer_by_package_scan_mobile2_lrs_path(manifest_id: @manifest.id)
        end
      elsif params[:manifest_number].present?
        flash[:warning] = " Enter Valid Trip " 
      end
    end
  end

  def update_add_unload_trailer_by_package_scan
    @manifest = Manifest.find_by_id(params[:manifest_id])
    if params[:lr_number].present?
      lr = current_user.find_deliverable_consignment_by_number(params[:lr_number])
      lr = nil if lr&.is_in_direct_delivery_sub_manifest
      if lr.present? && lr.added_to_manifest?(@manifest.try(:id))  
        if lr.unloaded?(@manifest.try(:id))  
          @message = "Package Already Unloaded"
        else
          if SidekiqWorker.is_worker_active?(AddAndUnloadTrailerByScanWorker)
            AddAndUnloadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              current_user.id,
              '',
              'all'
            )
          else
            @manifest.send_later(
              :add_and_unload_trailer_by_scan,
              lr,
              current_user,
              '',
              'all'
            )
          end          
          @message = "Successfully Unloaded LR"
        end
      elsif lr.present?
        begin
        if !lr.can_be_added_by_scan?(@manifest, current_user, "unload") 
          @message = "Can't Add & Unload Lr: #{lr.number}"
        elsif @manifest.add_lrs!([lr.id], lr.consignor_address_id)
          if SidekiqWorker.is_worker_active?(AddAndUnloadTrailerByScanWorker)
            AddAndUnloadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              current_user.id,
              '',
              'all'
            )
          else
            @manifest.send_later(
              :add_and_unload_trailer_by_scan,
              lr,
              current_user,
              '',
              'all'
            )
          end          
          @message = "Successfully Unloaded LR"
        else
          @message = "LR Unloading Failed"
        end
        rescue Exception => e
          @message = e.message.presence || "LR Unloading Failed"
        end
      elsif params[:lr_number].present?
        @message = "Couldn't find Lr"
      end
    elsif params[:package_label].present?
      lr = Lr.fetch_by_package_label(params[:package_label], @manifest.service_provider_id, false)
      lr = nil if lr&.is_in_direct_delivery_sub_manifest
      if lr.present? && lr.added_to_manifest?(@manifest.try(:id))
        if @manifest.package_unloaded?(params[:package_label])
          @message = "Package Already Unloaded"
        else
          if SidekiqWorker.is_worker_active?(AddAndUnloadTrailerByScanWorker)
            AddAndUnloadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              current_user.id,
              params[:package_label]
            )
          else
            @manifest.send_later(
              :add_and_unload_trailer_by_scan,
              lr,
              current_user,
              params[:package_label]
            )
          end          
          @message = "Successfully Unloaded Package"
        end
      elsif lr.present?
        begin
        if !lr.can_be_added_by_scan?(@manifest, current_user, "unload")
          @message = "Can't Add & Unload Lr: #{lr.number}"
        elsif @manifest.add_lrs([lr.id], lr.consignor_address_id)
          if SidekiqWorker.is_worker_active?(AddAndUnloadTrailerByScanWorker)
            AddAndUnloadTrailerByScanWorker.perform_async(
              @manifest.class.name,
              @manifest.id,
              lr.id,
              current_user.id,
              params[:package_label]
            )
          else
            @manifest.send_later(
              :add_and_unload_trailer_by_scan,
              lr,
              current_user,
              params[:package_label]
            )
          end          
          @message = "Successfully Unloaded Package"
        else
          @message = "Package Unloading Failed"
        end
        rescue Exception => e
          @message = e.message.presence || "Package Unloading Failed"
        end
      elsif params[:package_label].present?
        @message = "Couldn't find Package"
      end
    end
    if params["from_ajax"].to_s == "true"
      if params[:new_lrs].to_s == "true" && params["only_packages"].to_s == "false"
        @all_lrs = @manifest.reload.lrs.reject(&:is_in_direct_delivery_sub_manifest).map{ |lr| {:_id => lr.try(:number),:lr_number => lr.try(:number), :status => lr.unloaded?(@manifest.id), :scanned =>  nil, manifest: @manifest.id, action: "unload", :destination_code => lr.try(:delivery_branch_code)}}.flatten
      else params[:new_lrs].to_s == "true" && params["only_packages"].to_s == "true"
        @all_pkgs = @manifest.reload.lrs.reject(&:is_in_direct_delivery_sub_manifest).map{ |lr| lr.display_package_items.map{|_pi| {:_id => _pi.label,:lr_number => lr.try(:number), :status => @manifest.package_unloaded?(_pi.label), :scanned =>  nil, manifest: @manifest.id, action: "unload", :destination_code => lr.try(:delivery_branch_code)}}}.flatten
      end
      render json: {manifest_id: @manifest.id, all_pkgs: @all_pkgs.presence || [], all_lrs: @all_lrs.presence || [], package_label: params[:package_label], lr_number: lr.try(:number), lrs_count: @manifest.lr_count, message: @message}
    else
      @all_lrs = @manifest.reload.lrs.reject(&:is_in_direct_delivery_sub_manifest).map{ |lr| {:_id => lr.try(:number),:lr_number => lr.try(:number), :status => lr.unloaded?(@manifest.id), :scanned =>  nil, manifest: @manifest.id, action: "unload", :destination_code => lr.try(:delivery_branch_code)}}.flatten
      @all_pkgs = @manifest.lrs.reject(&:is_in_direct_delivery_sub_manifest).map{ |lr| lr.display_package_items.map{|_pi| {:_id => _pi.label,:lr_number => lr.try(:number), :status => @manifest.package_unloaded?(_pi.label), :scanned =>  nil, manifest: @manifest.id, action: "unload", :destination_code => lr.try(:delivery_branch_code)}}}.flatten
      render "update_add_unload_trailer_by_package_scan", manifest_id: @manifest.id
    end
  end

  def record_payment
     @payment_modes  = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Receipt", nil, false, true)
     @payment_tids = current_user.primary_facility&.payment_tids
  end

  def update_payment
    payments_params = [:lr, :invoice].map{|par| params[par].presence}.compact.uniq.first
    payment_id = @chargeable.update_payments(payments_params)
    payment = Payment.find(payment_id) if payment_id.present?
    if payment.present? && payment.payment_mode == Payment::PAYMENT_GATEWAY && payment.active?
      flash[:notice] = "Successfully initiated the payment"
      redirect_to show_payment_mobile2_lr_path(@lr, chargeable_id: @chargeable, chargeable_type: @chargeable&.class&.base_class&.name, payment_id: payment_id)
    elsif payment.present?
      flash[:notice] = "Successfully added advance paid entry"
      redirect_to params[:return_url].presence || deliver_mobile2_lr_path(@lr, manifest_id: params[:manifest_id])
    else
      @payment_modes  = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Receipt", nil, false, true)
      @payment_tids = current_user.primary_facility&.payment_tids
      flash[:error] = @chargeable&.errors.present? ?  @chargeable&.errors.full_messages&.join(",") :  "Could not add advance payment, please try again"
      redirect_to record_payment_mobile2_lr_path(@lr, chargeable_id: @chargeable,chargeable_type: @chargeable&.class&.base_class&.name, manifest_id: params[:manifest_id], amount: payments_params[:amount], payment_type: payments_params[:payment_type])
    end
  end

  def show_payment
    @payment = @chargeable&.payments&.find_by_id(params[:payment_id])
    if @payment.present?
      render
    else 
      flash[:error]= "Payment not found"
      redirect_to deliver_mobile2_lr_path(@lr, manifest_id: params[:manifest_id])
    end
  end

  def refresh_pg_payment
    @payment = @lr.payments.find_by_id(params[:payment_id])
    if @payment.present?
      @payment.check_pg_status
    else
      flash[:error] = "Payment not found"
    end
    redirect_to request.referer
  end

  def attach_pod
    @barcode_values        = [params[:number]]
    @barcode_values        = extract_values_from_img(params[:images].first).compact.flatten.uniq if params[:images].present?
    @attachment_inprogress = AttachmentInprogress.find_by_id(params[:aip_id]) if params[:aip_id].present?

    lr          = current_user.find_deliverable_consignment_by_number(@barcode_values.first) if @barcode_values.size == 1
    @attachable = get_attachable(lr) if lr.present?

    if @attachable.present? && !@attachable.delivered?
      flash[:error] = "Lr Not delivered - Please retry with delivered Lr" 
      redirect_to mobile2_dashboard_path
    end

    Attachment.transaction do
      if params[:images].present?
        @attachment_inprogress = @attachment_inprogress.presence || 
                                   (AttachmentInprogress.create!(barcode: @barcode_values.try(:first)) if @barcode_values.size < 2)
        @attachment            = @attachment_inprogress.attachments.create!(document: parse_image_data(params[:images].first), document_type: "EPOD") if @attachment_inprogress.present?
      end
    end
  end

  def upload_attachment
    get_attachable_lr_by_id(params[:id])

    if @attachable.present? && @attachable.move_inprogress_attachments(params[:inprogress_id], params[:description])
      flash[:notice] = "Attachment successful"
      render 'add_more_attachments', :id => @attachable.id
    else
      flash[:error]  = "Attachment failed - Please retry"
      redirect_to mobile2_dashboard_path
    end
  end

  def add_more_attachments
    get_attachable_lr_by_id(params[:id])
    _is_pod = [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE].include?(params[:doc_type])

    if _is_pod
      _barcode_values = extract_values_from_img(params[:images].first).compact.flatten.uniq
      _is_verified    = _barcode_values.size == 1 && _barcode_values.first == @attachable.try(:number)
      _verified_by    = _is_verified ? Attachment::VERIFIED_BY_SYSTEM : nil
    end

    flag = @attachable.present?

    flag &&= Lr.shipx_transaction do
      attrs = {document: parse_image_data(params[:images].first), document_type: params[:doc_type]}
      attrs = attrs.merge(is_verified: _is_verified, verified_by: _verified_by) if _is_pod
      attachment = @attachable.attachments.create!(attrs)
      if _is_pod 
        event_type = attachment.pod_event_type
        if event_type.present? && @attachable.respond_to?(:pod_event_already_recorded?) &&
            @attachable.respond_to?(:record_pod_event!) && !@attachable.pod_event_already_recorded?(event_type)
          @attachable.record_pod_event!(current_user.facility, current_user.id, Time.current, nil, event_type, true)
        end
      end
    end

    if flag
      flash[:notice] = "Attachment Successful"
    else
      flash[:error]  = "Attachment Failed"
    end

    if params[:redirect_to].present?
      url = params.fetch(:request_to)
      redirect_to request.referer+"&request_to="+url 
    else
      redirect_to request.referer if params[:other_attachment].present?
    end    
  end

  #attach documents
  def lr_entry_pod_attachments
  end

  def get_pod_attached_lr
    lr = current_user.find_deliverable_consignment_by_number(params[:lr_number])
    @attachable = get_attachable(lr) if lr.present?
    if @attachable.present?
      render 'get_pod_attached_lr'
    else
      flash[:error] = "Lr not found"
      redirect_to lr_entry_pod_attachments_mobile2_lrs_path
    end
  end

  def scan_delivery_packages
    if @lr.display_package_items.size == @lr.number_of_package_labels
      @all_pkgs = @lr.display_package_items.map{|_pi| {:_id => _pi.label, :lr_content_id => _pi.lr_content_id, :lr_number => @lr.try(:number), :is_delivered => _pi.is_delivered?, :is_damaged => _pi.is_damaged?}}
    else
      flash[:error] = "Please Generate Package Labels"
      redirect_to deliver_mobile2_lr_path(@lr, manifest_id: params[:manifest_id])
    end
  end

  def update_delivery_packages
    master_lr = @lr.display_package_items.first.try(:lr)
    if master_lr.present? && @lr.display_package_items.detect{|_pi| !_pi.is_delivered?}.present? && params['data'].present? && master_lr.update_packages_delivered!(JSON.parse(params['data']).to_a)
      if @lr.try(:number_of_package_labels) == @lr.display_package_items.map(&:reload).select(&:is_delivered?).size
        flash[:notice] = "Successfully Packages Scanned"
      else
        flash[:error] = "Partially Packages Scanned"
      end
      redirect_to deliver_mobile2_lr_path(@lr, manifest_id: params[:manifest_id], scanned_labels: true)
    else
      flash[:error] = "Unable to update Package Scan"
      redirect_to deliver_mobile2_lr_path(@lr, manifest_id: params[:manifest_id])
    end
  end

  def new_additional_lr
    @consignment, @service_providers = @lr.dup, []
    build_lr_contents_to_lr(@consignment, @lr)
    @company = @manifest.get_primary_service_provider_for_outsourced_lr_creation.presence || @manifest.lane.company_group_holder.presence
  end

  def create_additional_lr
    if @manifest.can_create_outsourced_lr_with_secondary? && @lr.outsourced_lr?
      @consignment = @lr.master_lr.dup
      params[:lr][:shipper_id] = ""
    else
      @consignment = @lr.dup
    end
    reset_additional_lr_attributes(@consignment)
    check_consumer_for_consignor
    check_consumer_for_consignee
    if params['lr'].try(:[], :consignee_address_id).blank? || params['lr'].try(:[], :consignee_company_id).blank?
    end
    begin
      TransportOrder.transaction do
        @consignment.confirm_lr_new_transaction(params['lr'], @manifest)
        @consignment =  @consignment.reload.outsourced_lr if @manifest.can_create_outsourced_lr_with_secondary? && @consignment.outsourced?
        if params[:lr].try(:[], :loading_finished_at).present?
          pickup = params[:lr][:loading_finished_at].presence && Time.zone.parse(params[:lr][:loading_finished_at])
          @consignment.record_pickup_and_save(current_user, {loading_finished_at: pickup, pickedup_through: params[:lr][:pickedup_through].presence || 'Mobile2App'})
        end
        pickup_manifest = @consignment.confirmed? ? @lr.active_pickup_manifest : nil
        if pickup_manifest.present?
          pickup_manifest.add_lrs([@consignment.id], pickup_manifest.origin_facility)
          pickup_manifest.unload_lrs([@consignment], pickup_manifest.final_destination_facility, current_user) if params[:can_unload] == "true"
        end
        flash[:success] = "Successfully created consignment"
        redirect_to lrs_list_mobile2_manifest_path(@manifest)
      end
    rescue Exception => e
        message = "#{e.message.split(',').uniq.join(',')}"
        # begin
        #  lr_get_or_build_procurement = @consignment.get_or_build_procurement(current_user, create_responses=false)
        # rescue => e
        #   message += ", #{e.message}"
        # end
        # @service_providers = @consignment.outsourced? ? current_company.valid_vendor_list_for(lr_get_or_build_procurement) : []
        @company = @manifest.get_primary_service_provider_for_outsourced_lr_creation.presence || @manifest.lane.company_group_holder.presence
        flash[:warning] = message
        @consignment = @company.lrs.build(params[:lr]) if @manifest.can_create_outsourced_lr_with_secondary? && @consignment.outsourced?
        @consignment.lr_contents.delete_all
        build_lr_contents_to_lr(@consignment, @lr)
        render :action => 'new_additional_lr'
    end
  end

  def mobile_print
    if @lr.canceled?
      flash[:error] = "Consignment is canceled"
      redirect_to lr_details_mobile2_manifest_path(@lr.try(:manifests)[0], lr: @lr)
    else
       begin
         TransportOrder.transaction do
            outsourced_lr = @lr.outsourced_lr.presence
            @lr = outsourced_lr if outsourced_lr.is_a?(Lr)
            @lr.generate_barcode
            @lr.increment_print_count!
            print_template_name = @lr.mobile_print_template(current_company)
            render_print(print_template_name, @lr.print_xml, [@lr.shipper_id, @lr.service_provider_id].compact, @lr.provided_service_name)
          end
        rescue Exception => e
            err_msg = e.to_s.include?("data is not valid")? "Consignment No is not valid" : e.to_s
            flash[:error] = err_msg
            redirect_to :back
        end
    end
  end

  def get_package_label_print_layout
    companies = [@lr.original_shipper_id, @lr.shipper_id, @lr.service_provider_id].compact
    print_template_name = @lr.print_labels_template(current_company)
    @print_format_names = @lr.package_label_print_formats
  end

  private

  def check_consumer_for_consignee
    @consignment.consignee_address_id = params['lr'].try(:[], :consignee_address_id)
    @consignment.consignee_company_id = params['lr'].try(:[], :consignee_company_id)
    @consignment.consignee_company_name = params['lr'].try(:[], :consignee_company_name)
    @consignment.consignee_address_line1 = params['lr'].try(:[], :consignee_address_line1)
    @consignment.consignee_address_line2 = params['lr'].try(:[], :consignee_address_line2)
    @consignment.consignee_address_line3 = params['lr'].try(:[], :consignee_address_line3)
    @consignment.consignee_name = params['lr'].try(:[], :consignee_name)
    @consignment.consignee_email = params['lr'].try(:[], :consignee_email)
    @consignment.consignee_phone = params['lr'].try(:[], :consignee_phone)
    @consignment.consignee_city = params['lr'].try(:[], :consignee_city)
    @consignment.consignee_pin = params['lr'].try(:[], :consignee_pin)
    @consignment.consignee_state = params['lr'].try(:[], :consignee_state)
  end

  def check_consumer_for_consignor
    @consignment.consignor_address_id = params['lr'].try(:[], :consignor_address_id)
    @consignment.consignor_company_id = params['lr'].try(:[], :consignor_company_id)
    @consignment.consignor_company_name = params['lr'].try(:[], :consignor_company_name)
    @consignment.consignor_address_line1 = params['lr'].try(:[], :consignor_address_line1)
    @consignment.consignor_address_line2 = params['lr'].try(:[], :consignor_address_line2)
    @consignment.consignor_address_line3 = params['lr'].try(:[], :consignor_address_line3)
    @consignment.consignor_name = params['lr'].try(:[], :consignor_name)
    @consignment.consignor_email = params['lr'].try(:[], :consignor_email)
    @consignment.consignor_phone = params['lr'].try(:[], :consignor_phone)
    @consignment.consignor_city = params['lr'].try(:[], :consignor_city)
    @consignment.consignor_pin = params['lr'].try(:[], :consignor_pin)
    @consignment.consignor_state = params['lr'].try(:[], :consignor_state)
  end

  def build_lr_contents_to_lr(consignment, lr)
    lr.display_lr_contents.each do |lr_content|
      consignment.lr_contents.new({product_id: lr_content.product_id, product_name: lr_content.product_name, unit_type: lr_content.unit_type, length: lr_content.length, width: lr_content.width, height: lr_content.height, weight_input: lr_content.weight_input, weight_measure: lr_content.weight_measure, uom: lr_content.uom})
    end
  end

  def get_attachable_lr_by_id(id)
    lr = Lr.find_by_id(params[:id])
    get_attachable(lr) if lr.present?
  end

  def get_attachable(_obj)
    attachable_type = _obj.try(:type).try(:underscore)
    unless ATTACHABLE_MODELS.include?(attachable_type)
      flash[:error] = "Cannot attach any image for " + attachable_type
      redirect_back_or_default(mobile2_dashboard_path)
    else
      attachable_id = _obj.try(:id)
      model_name    = attachable_type.camelize
      @attachable   = current_user.find_record(model_name, attachable_id)
      @attachable   = current_user.find_deliverable_consignment_by_id(attachable_id) if @attachable.blank? && model_name == 'Lr'
      if @attachable.blank?
        flash[:error] = "Cannot find " + model_name
        redirect_back_or_default(mobile2_dashboard_path)
      end
      @attachable
    end
  end

  def get_manifest
    @manifest = @lr.manifests.find_by_id(params[:manifest_id])
  end

  def extract_values_from_img(img)
    img_path = parse_image_data(img).tempfile.path
    input = Magick::Image.read(img_path).first

    begin
      input.format = 'PGM'
      image = ZBar::Image.from_pgm(input.to_blob)
    rescue
      input.format = 'JPEG'
      image = ZBar::Image.from_jpeg(input.to_blob)
    end

    values = []
    image.process.each do |result|
      values << result.data
    end
    return values
  end

  def set_lr
    @lr = Lr.find_by_id(params[:id]) if params[:id].present?
  end

  def get_chargeable
    chargeable_type = params[:chargeable_type]
    unless CHARGEABLE_MODELS.include?(chargeable_type)
      flash[:error] = "Sorry, it's not a valid url."
      redirect_back_or_default('/') 
    else
      chargeable_id = params[:chargeable_id]
      model = eval chargeable_type.camelize
      @chargeable = model.find(chargeable_id)
      unless @chargeable.present? && current_user.has_access?(@chargeable)
        flash[:error] = "Sorry, you are not allowed to access that page."
        redirect_to request.referer
      end
      @chargeable
    end
  end

  def delivery_attempt_attrs(param_attrs)
    param_attrs = {} if param_attrs.blank?
    Hash.new.tap do |hash|
      hash["delivery_attempt_failed"] = true
      hash["current_user_id"] = @current_user.id
      hash["delivered_at"] = get_valid_time_for(param_attrs["recorded_at"].presence)
      hash["delivery_notes"] = get_exception_note(param_attrs['reason_for_delay'],param_attrs['notes'])
      hash["delivery_reported_by"] = @current_user.name
      hash["notes"] = param_attrs['notes']
      hash['delivery_lat'] = param_attrs['delivery_lat'].presence
      hash['delivery_lng'] = param_attrs['delivery_lng'].presence
      hash['delivery_attempt_reason_code_id'] = param_attrs['reason_for_delay'].presence
    end
  end

  def parse_image_data(base64_image)
    base64_image = base64_image.split(",")
    referer, filename, org_content_type, attr_name, = base64_image[0..3]
    base64_image = base64_image[4..-1].join(',')
    in_content_type, encoding, string = base64_image.split(/[:;,]/)[1..3]
    ref = referer.gsub!('update', 'record')
    @referer = ref.presence || referer
    @tempfile = Tempfile.new(filename)
    @tempfile.binmode
    @tempfile.write Base64.decode64(string)
    @tempfile.rewind
    # for security we want the actual content type, not just what was passed in
    # content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
    content_type = MIME::Types.type_for("#{filename}").first.content_type
    headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"

    # we will also add the extension ourselves based on the above
    # if it's not gif/jpeg/png, it will fail the validation in the upload model
    extension = content_type.match(/gif|jpeg|png/).to_s
    ActionDispatch::Http::UploadedFile.new({
      headers: headers,
      tempfile: @tempfile,
      content_type: content_type || org_content_type,
      filename: filename
    })
  end


  def validate_for_delivery(consignment)
    !consignment.delivered? && consignment.can_be_delivered?
  end
  
  def delivery_attrs(param_attrs, consignment, scanned_labels= false)
    Hash.new.tap do |hash|
      hash["delivered_to_contact_name"] = param_attrs["delivered_to_contact_name"].presence || consignment.consignee_name
      if param_attrs['delivered_to_contact_phone_number'].present?
        number = TranstechHelper.normalize_phone(param_attrs['delivered_to_contact_phone_number'],false,param_attrs['delivered_to_country_code'])
        hash["delivered_to_contact_name"] += "( #{number})"
      end
      hash["delivered_at_location"] = param_attrs["delievered_at_location"].presence || consignment.destination_full_name
      hash["delivered_at"] = get_valid_time_for(param_attrs['delivered_at'])
      hash['delivered_through'] = param_attrs['delivered_through'].presence || 'Mobile2App'
      hash["delivery_notes"] = param_attrs["delivery_notes"]
      hash['delivery_lat'] = param_attrs['delivery_lat'].presence
      hash['delivery_lng'] = param_attrs['delivery_lng'].presence
      hash['temperature']  = param_attrs['temperature'].presence
      if consignment.seal_number_required?
        hash["is_seal_intact"] = param_attrs['is_seal_intact']
        hash["is_seal_mismatch"] = param_attrs['is_seal_mismatch']
        hash["actual_seal_number"] = param_attrs['actual_seal_number']
      end

      hash['delivery_ref1_type'] = param_attrs['delivery_ref1_type'].presence
      hash['delivery_ref2_type'] = param_attrs['delivery_ref2_type'].presence
      hash['delivery_ref1']      = param_attrs['delivery_ref1'].presence
      hash['delivery_ref2']      = param_attrs['delivery_ref2'].presence
      hash['reason_for_delay_code_id'] = param_attrs['reason_for_delay_code_id'].presence
      hash['skip_late_delivery_reason'] = param_attrs['skip_late_delivery_reason'].presence
      hash["pending_charge_updates"] = false
      hash["current_user_id"] = @current_user.id
      hash["skip_dispatch_date_validation"] = 'true'
      hash["is_delivery_by_package_scan"] = 'true'
      #if params[:lr][:document].present? 
        #hash["is_pod_copy_received"] = 'true'
        #hash["attachments"] = @lr.attachments
      #end

      if param_attrs['cod_payment_attributes'].present?
        hash['cod_payment_attributes'] = param_attrs['cod_payment_attributes']
      end
  
        delivered = param_attrs["units_delivered"].try(:to_i)
        damaged = param_attrs["units_damaged"].try(:to_i)
        if consignment.number_of_packages < delivered 
          raise APIError.new(message: "Cannot deliver more than #{consignment.number_of_packages} packages", status: APIError::RecordInvalid, code: "API00015") 
        elsif delivered < damaged
          raise APIError.new(message: "Number of damaged packages should be less than delivered packages", status: APIError::RecordInvalid, code: "API00016") 
        end
        hash["lr_contents_attributes"] = get_lr_contents_attributes(consignment.contents, delivered, damaged, scanned_labels)
    end
  end
  
  def get_valid_time_for(time)
    current_time = Time.current
    return current_time unless time.present? && (time.is_a?(String) || time.is_a?(Time))
    time = Time.zone.parse(time) if time.is_a?(String)
    time > current_time ? current_time : time
  end
  
  def get_lr_contents_attributes(contents, delivered, damaged, scanned_labels)
    return {} if contents.blank? || delivered < 0 || damaged < 0 || delivered + damaged == 0
    Hash.new.tap do |outer|
      contents.each_with_index do |content, index|
        outer[index.to_s] = Hash.new.tap do |inner|
          inner["id"] = content.id
          inner["units"] = content.units
          if scanned_labels.to_s == "true"
            inner["units_delivered"] = content.units_delivered
            inner["units_damaged"] = content.units_damaged
          else
            total = content.units
            inner["units_delivered"] = (total >= delivered) ? delivered : total
            delivered -= inner["units_delivered"]
            inner["units_damaged"] = (inner["units_delivered"] >= damaged) ? damaged : inner["units_delivered"]
            damaged -= inner["units_damaged"]
          end
        end
      end
    end
  end

  def validate_lr(number, lr)
    message = ""
    if lr.blank?
      message ="Invalid LR #{number}"
    elsif ["delivered", "canceled"].include?(lr.state)
      message ="Lr #{number} already Delivered/Canceled"
    elsif !(lr.can_record_delivery_offline?)
      message ="Lr #{number} cannot be delivered"
    elsif lr.can_be_dispatched?
      message ="Lr #{number} is not dispatched"
    elsif !lr.can_be_delivered?
      message ="Lr #{number} cannot be delivered"
    end
    message
  end

  def get_exception_note(reason_code_id, note)
    reason_code = CategoryCode.find_by_id(reason_code_id).try(:name) if reason_code_id.present?
    [reason_code, note].reject(&:blank?).join(" - ").presence || "Delivery Attempt Failed"
  end

  def reset_additional_lr_attributes(consignment)
    consignment.contract_id = consignment.invoice_id  = consignment.rating_rule_id = consignment.state = consignment.is_closed = consignment.outsourced_from_lr_id = nil
    consignment.total_charge = 0
    consignment.current_location_facility_id = nil
  end

end
