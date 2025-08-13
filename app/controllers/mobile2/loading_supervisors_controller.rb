class Mobile2::LoadingSupervisorsController  < Mobile2::Mobile2Controller
layout 'mobile2'
before_action :get_document,     :only => [:update_vehicles,:lrs_list,:dispatch_form,:place_vehicle,:edit_vehicle,:get_vehicle_number_scan,:new_lr,:get_lr_number_scan, :create_lr, :update_vehicle, :manage_dispatch,:email_form,:email,:print,:email_lrs_form]
before_action :get_request,      :only => [:new_lr,:create_lr]
before_action :only => [:attach_pod_redirect] {|c| c.authorize_filter([:record_pod_for_mobile2])}
def index
  if params[:srch_term].present?
    vids = Vehicle.where('registration_number like ?', params[:srch_term].likefy).pluck(:id)
    query = current_user.employed_by.challans.where("state <> ?", Lr::CANCELED)
    if vids.present?
      query = query.where('number like ? OR vehicle_id in (?)', "#{params[:srch_term]}%", vids)
    else
      query = query.where('number like ?', "#{params[:srch_term]}%")
    end
    @challans = query.paginate(:page => params[:page])
  else
	  #@challans = current_company.challans_or_outgoing_lrs.where(:state => Lr::CREATED).where('type = ? OR shipper_id != service_provider_id', 'Challan').order('id DESC').paginate(:page => params[:page])
    @challans = current_user.employed_by.challans.where(state: Lr::CREATED).where("exists (select 1 from responses where serving_facility_id in (?) and request_id in (select requestable_id from requests where id = transport_orders.request_id and requestable_type = 'Request'))", current_user.facility_ids).paginate(page: params[:page].presence || 1)
  end
end

def indent_tab
    @quotes = indent_tab_query.uniq.select(&:pending_vehicle_placed?)
    @quotes += indent_tab_query.uniq.select(&:pending_ba?)
end

def indent_tab_query
  query = Quote.where('requests.status in (?)',[Quote::PROCESSED, Quote::PROCESSING, Quote::CONSIGNMENTS_CREATED])
  .where('requests.requestable_id is null and requests.requestable_type is null and requests.is_booked=true')
  .joins(:quote_service_provider_responses)
  .where('responses.service_provider_id = ?', current_company.id)
  .includes(procurement_requests: :challans)
  .includes(challans: :events).order('requests.id desc')

  query = query.where("responses.serving_facility_id IN (?)",current_user.facility_ids) unless current_user.has_privilege?(:search_consignment_across_facilities)
  return query
end

def new_challan
  @requestable   = Request.find_by_id(params[:requestable_id])
  if @requestable.present?
    @procurement_request = @requestable.procurement_requests.try(:last).presence || @requestable.build_new_procurement_request
    @response = @procurement_request.booked_response
    if @response.present? #Already Book only challan creation pending
      @document = current_company.build_document_from_procurement_response(@response)
      @document.all_documents_for_quote_created = @requestable.last_document_for_request?
    else
      @document = @procurement_request.is_full_load? ? current_company.challans.new : current_company.outgoing_lrs.new
    end
  else
    flash[:error] = "Unable to create Challan"
    render :action => "new_challan"
  end
end

def create_challan
   @requestable   = Request.find_by_id(params[:requestable_id])
  if @requestable.present?
    @procurement_request = @requestable.procurement_requests.try(:last).presence || @requestable.build_new_procurement_request
    @procurement_request.current_user = current_user
    @procurement_request.can_request_create_responses = false
    @response = @procurement_request.booked_response
    if @response.present? #Already Book only challan creation pending
      @document = current_company.build_document_from_procurement_response(@response)
      @document.all_documents_for_quote_created = @requestable.last_document_for_request?
    else
      @document = current_company.challans.new
    end
    service_provider = ServiceProvider.find_by_id(params[:challan].try(:[], :service_provider_id))

    flag = Quote.shipx_transaction do
      @procurement_request.save

      if @procurement_request.is_a?(Quote) &&  @procurement_request.permissions.blank?
        @procurement_request.initialize_permissions
        @procurement_request.permissions.map(&:save)				  
      end

      if @response.blank?
        @response = @procurement_request.book_response_now(service_provider)
        @document = current_company.build_document_from_procurement_response(@response)
      end
      @document.assign_attributes(params[:challan])
      @document.create_and_propagate!
    end
    if flag
      flash[:notice] = "Challan created successfully"
      redirect_to indent_tab_mobile2_loading_supervisors_path
    else
      error_msg = @document.errors.messages[:base]
      flash[:error] = error_msg[0] if error_msg.present?
      flash[:error] = "Unable to create Challan" unless error_msg.present?
      render :action => "new_challan"
    end
  else
    flash[:error] = "Unable to create Challan"
    render :action => "new_challan"
  end
end

def find_or_create_driver(name, license_number, mobile_number,country_code)
  mobile_number = TranstechHelper.normalize_phone(mobile_number, false,country_code)
  if name.present? && (license_number.present? || mobile_number.present?)
    d = Driver.where(mobile_number: mobile_number).last if mobile_number.present?
    if d &&  d.name.downcase != name.downcase
        raise "The number is already associated with driver #{d.name}. Do you want to continue ?"
    elsif d
      d.license = license_number if license_number.present? && d.license != license_number
      d.save! if d.changed?
    else
      d = Driver.create!(:name => name, :mobile_number => mobile_number,:country_code => country_code ,:license => license_number)
    end
    #test case 1 
    #d.send_later(:driver_subscription, [current_company_id, params[:service_provider_id]])
    #sidekiq
    if SidekiqWorker.is_worker_active?(DriverSubscriptionWorker)
      Rails.logger.info("loading-mobil2-controller---DriverSubscriptionWorker---")
      DriverSubscriptionWorker.perform_async(d.id, current_company_id, params[:service_provider_id])
    else
      Rails.logger.info("loading-mobil2-controller---driver_subscription---")
    d.send_later(:driver_subscription, [current_company_id, params[:service_provider_id]])
    end    
    d
  end
end

def add_edit_driver
  begin
    _driver = find_or_create_driver(params[:driver1_name], params[:driver1_license], params[:driver1_mobile_number],params[:driver1_country_code]) if params[:driver1_mobile_number].present?
    if _driver.present?
      _driver.update_attributes(:license => params[:driver1_license])
      render json: {"data" => _driver.id}
    else
      render json: {"data" => nil}
    end
  rescue Exception => e
    render json:  {:error => e.message}
  end
end

def lrs_list
	store_location
end

def edit_vehicle
end

def update_vehicles
  ph1 = TranstechHelper.normalize_phone(params["driver1_mobile_number"],false,params["driver1_country_code"])
  ph2 = TranstechHelper.normalize_phone(params["driver2_mobile_number"],false,params["driver2_country_code"])
  driver1 = Driver.find_by_name_and_mobile_number(params["driver"]["driver1_name"],"#{ph1}")
  driver2 = Driver.find_by_name_and_mobile_number(params["driver"]["driver2_name"],"#{ph2}")
  params["driver1_id"] = driver1.try(:id)
  params["driver2_id"] = driver2.try(:id)
  if @document.update_vehicle_number(params['vehicle_number'], params["truck_category_id"], params["driver1_id"], params["driver2_id"])
    @document.update_gps_device_id(params[:attr_gps_device_id]) if params[:attr_gps_device_id].present?
    @document.update_pan_number!(params["toe"]["pan_number"])   if params["toe"]["pan_number"].present?
    flash[:notice] = "Vehicle/Driver detail was changed successfully."
    redirect_to lrs_list_mobile2_loading_supervisors_path(:id => @document)
  else
    error_msg = @document.errors.messages[:base]
    flash[:error] = error_msg[0] if error_msg.present?
    flash[:notice] = "Enter proper vehicle number or mobile number." unless error_msg.present?
    render :action => "edit_vehicle"
  end
end

  def get_vehicle_number
    vehicle_number = params[:vehicle_number]
    if vehicle_number.present?
      vehicle = Vehicle.find_by_registration_number(Vehicle.sanitize(vehicle_number))
      if vehicle.present? && vehicle.try(:attached_vehicles).present?
        challan = Challan.find(params[:challan_id])
        _at_vehilce = vehicle.attached_vehicles.where(service_receiver_id: challan.shipper_id)
        at_vehicle = _at_vehilce.select { |v| challan.ready_for_pickup_at >= v.starts_at && challan.ready_for_pickup_at <= v.ends_at }.last unless challan.ready_for_pickup_at.blank?
        at_vehicle = _at_vehilce.select { |v|  Time.now  >= v.starts_at &&  Time.now  <= v.ends_at }.last unless at_vehicle.present?
        if at_vehicle.present?
          render json: { service_provider: at_vehicle.service_provider, vehicle: at_vehicle.vehicle.truck_category}
        else
          render json:  {vehicle: vehicle.truck_category}
        end
      else
        if vehicle.present? && vehicle.vehicle_availability.present?
          av_vehicle = vehicle.vehicle_availability
          render json:  {service_provider: av_vehicle.service_provider, vehicle: av_vehicle.truck_category}
        elsif vehicle.present? && vehicle.try(:truck_category).present?
          render json:  { vehicle: vehicle.truck_category}
        else
          render json: false
        end
      end
    else
      render json:  false
    end
  end

def get_vehicle_number_scan
  render 'edit_vehicle', vehicle_number: params[:vehicle_number]
end

def get_lr_number_scan
  @document.find_or_create_trip_by_challan if @document.can_create_trip_lr?
  @quote = @document.requestable
  @lr = Lr.build_lr_from_quote(@quote)
  @lr.build_lr_contents
  @lr_contents = @lr.lr_contents.select { |s| s.product_name.present? }
  @lr.from_challan_id = @document.id if params[:id]
  render 'new_lr', number: params[:number]
end

def new_lr
  lane = Manifest.where(from_challan_id: @document.id).map(&:lane).compact.first
  if lane.blank?
    lr = Lr.where(from_challan_id: @document.id).uncanceled.first
    lane = @document.find_lane_by_lrs(lr) if lr.present?
  end
  if @document.can_create_trip_lr? && lane.blank?
      flash[:error] = "Valid Lane is not present."
    redirect_to lrs_list_mobile2_loading_supervisors_path(:id =>@document.id)
  else
    @lr = Lr.build_lr_from_quote(@quote)
    @lr.build_lr_contents
    @lr_contents = @lr.lr_contents.select { |s| s.product_name.present? }
    @lr.from_challan_id = @document.id if params[:id]
    @lr.lane_id = lane.try(:id)
  end
end

def create_lr
  @lr = @quote.lrs.build(params[:lr]) if params[:lr].present?
  @lr.consigonor_country_code = TranstechHelper.get_country_code(@lr.consignor_phone)
  @lr.consignee_country_code = TranstechHelper.get_country_code(@lr.consignee_phone)
  if @lr.present?
    if @lr.create_and_record_pickup_if_required(current_user, {pickedup_through: params[:lr][:pickedup_through].presence || 'Mobile2App'})
      @lr.create_or_update_transport_order_extension!(params["toe"])
      flash[:notice] = "Successfully created consignment #{@lr.number}."
      redirect_to lrs_list_mobile2_loading_supervisors_path(:id=>@document.id)
    else
      @lr.build_lr_contents unless @lr.lr_contents.present?
      @lr_contents = @lr.lr_contents.select { |s| s.product_name.present? }
      @lr.attributes = @quote.lrs.build(params[:lr]).attributes #flushing out all default values set by before create/save
      render :action => 'new_lr'
    end
  else
    redirect_to lrs_list_mobile2_loading_supervisors_path(:id=>@document.id)
  end
end

def refresh_permits_list
    respond_to do |format|
      format.js
    end
  end

def email_form
  @email_ids = @document.request.try(:consignor_email)
  render_facebox_block
end

def email_lrs_form
    @email_ids = @document.requestable.try(:consignor_email) if @document.requestable.respond_to?(:consignor_email)
    render_facebox_block
end

def email
  if !current_user.has_privilege?('email_lr')
    flash[:error] = "Permission Denied"
  else
    if params[:email_ids].present?
      email_ids = [params[:email_ids]].flatten
      if params[:type].present? 
         TransportOrder.transaction do 
          safe_emails = Array(email_ids).map(&:to_s)  # JSON-friendly
          if SidekiqWorker.is_worker_active?(GenerateLrsPdfMailWorker)
            Rails.logger.info "generate_lrs_pdf_mail → Sidekiq queue"
            GenerateLrsPdfMailWorker.perform_async(
              @document.id,           # challan_id
              safe_emails,
              current_company.id,
              current_user.id
            )
          else
            Rails.logger.info "generate_lrs_pdf_mail → fallback DelayedJob"
            @document.delay.generate_pdf_and_send_all_lrs_email(
              email_ids,
              current_company,
              current_user
            )
          end
          #@document.delay.generate_pdf_and_send_all_lrs_email(email_ids, current_company, current_user)
        end
      else
         TransportOrder.transaction do 
          if SidekiqWorker.is_worker_active?(GeneratePdfSendMailChallanWorker)
            Rails.logger.info("loading-supervisor-controller---GeneratePdfSendMailWorker---")
            GeneratePdfSendMailChallanWorker.perform_async(@document.class.name, @document.id, email_ids, current_company.id, current_user.id)
          else
            Rails.logger.info("loading-supervisor----delayed-job---")
            @document.delay.generate_pdf_and_send_email(email_ids, current_company, current_user)
          end
         end
      end
      flash[:notice] = "Job was successfully submitted to send email"
      redirect_back_or_default lrs_list_mobile2_loading_supervisors_path(:id=>@document.id)
    else
      flash[:error] = "Please provide email id" 
      render :action => 'email_form'
    end
  end 
end

def print
  TransportOrder.transaction do 
    outsourced_lr = @document.outsourced_lr.presence
    @document = outsourced_lr if outsourced_lr.is_a?(Lr)
    @document.generate_barcode
    @document.increment_print_count!
    print_template_name = @document.print_template(current_company)
    render_print(print_template_name, @document.print_xml, [@document.service_provider_id].compact, @document.provided_service_name)
  end
end

def attachments
  begin
    if params[:images].present?
       params[:challan][:document] = parse_image_data(params[:images].first)
       attach = params[:challan].slice(:document_type, :document)
       lr = Lr.find_by_id(params[:lr_id])
     end
  if lr.attachments.create!(document: attach[:document], document_type: attach[:document_type])
     flash[:success] = "Successfully attached document"
   else
     flash[:warning] = "Sorry, could not attach document:"
  end
  rescue Exception => e
    flash[:warning] = "Sorry, could not attach document: #{e.message.sub(/.*?,/, '').to_s }"
  end
   redirect_to lrs_list_mobile2_loading_supervisors_path(:id=>params[:id])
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

def dispatch_form
  if params[:lr_id].present?
    eventable = Lr.find_by_id params[:lr_id]
  elsif params[:manifest_id].present?
    eventable = Manifest.find_by_id params[:manifest_id]
  end
  @event = build_new_event(eventable)
  @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(eventable.class.name, Event::DISPATCHED).try(:id)
end

def place_vehicle
  @event = build_new_event(@document)
  @event.event_master_record_id = EventMasterRecord.find_by_entity_type_and_name(@document.class.name, Event::VEHICLE_PLACED).try(:id)
end

def event_update
  begin
  eventable_type = params[:eventable_type]
  if eventable_type == 'Manifest'
    manifest = Manifest.find_by_id(params[:eventable_id])
    if manifest.dispatch(params[:event])
      flash[:success] = "Successfully recorded dispatch"
    else
      flash[:error] = "Can not dispatch this trip"
    end
    redirect_to mobile2_loading_supervisors_path
  elsif eventable_type == 'TransportOrder'
    trp = TransportOrder.find_by_id(params[:eventable_id])
    event  = trp.events.build
    event_description = "Vehicle #{trp.vehicle_number} is Placed."
    params[:event][:description] = params[:event][:description].present? ? event_description + "(" +params[:event][:description]+ ")" : event_description  if params[:from_place_vehicle] == "true"
    if event.update_attributes(params[:event])
      flash[:success] = "Successfully recorded event update."
      unless params[:from_place_vehicle]== "true"
       redirect_to mobile2_loading_supervisors_path
      else
       redirect_to lrs_list_mobile2_loading_supervisors_path(:id =>trp.id)
      end
    else
      flash[:error] = "Vehicle already part of consignment #{trp.number}"
      redirect_to mobile2_loading_supervisors_path
    end
  end
   rescue Exception => e
    flash[:error] = "#{e.to_s}"
    redirect_to mobile2_loading_supervisors_path
  end
end

protected

def get_document
  @document = current_company.challans.find_by_id(params[:id]) || current_company.outgoing_lrs.find_by_id(params[:id])
  if @document.blank? && current_company.is_a?(ServiceProvider)
    @document = current_company.incoming_challans.find_by_id(params[:id]) || current_company.lrs.find_by_id(params[:id])
  end
  if @document.blank?
    flash[:error] = "Sorry, no such page found."
    redirect_to_referer_or_default(loading_supervisor_path)
  end
  end

def get_response
  @response             = QuoteServiceProviderResponse.find_by_id(params[:response_id])
  @procurement_request  = @response.request # hack, ideally should be stored in challan
  c_id                  = current_company_id
  if @procurement_request.manageable?(c_id) || @response.manageable?(c_id)
    @requestable = @procurement_request.requestable # hack, ideally should be stored in challan
  else
    render "#{Rails.root.to_s}/public/404.html"
  end
end

def get_request
  @quote = @document.request.requestable
  @booked_service_provider_response = @quote.booked_service_provider_response if @quote.is_booked
  if @booked_service_provider_response.nil?
    flash[:notice] = "Quote R#{params[:quote_id]} is not booked."
    redirect_back_or_default(bookings_path)
  end
end

def find_or_create_vehicle(number)
  if number.present?
    v = Vehicle.find_by_registration_number(number)
    requested_truck_category = params[:manifest][:truck_category_id]
    v ? v : Vehicle.create!(registration_number: number, truck_category_id: requested_truck_category)
  end
end

end
