class PodZipAsyncRequest

	def initialize(request, current_user)
    @request = request
    @current_user = current_user
  end

  def generate_pods_zip(criteria)
 		@request.update_attributes!(:status => AsyncRequest::STATUS_PROCESSING) 
		params = ActiveSupport::JSON.decode(criteria)
  	company = in_service_provider(params[:lr]).presence || @current_user.company
  	lrs = get_lrs(params, company)
  	if lrs.present?
    	prepare_pods_zip(lrs, params)
    else
    	@request.update_attributes(:remarks => "No consignments found for the given criteria", :status => AsyncRequest::STATUS_COMPLETED )
    end
  end

  def email_template
    'email_pod_zip'
  end

  def print_xml(params=nil, pod_image_url)
  	#@request.pod_zip_print_xml(@current_user) #previously did it this way
  	return if params.blank?
	 	date_type = params['lr']['date_type'].humanize if params.present?
	 	start_date = params['lr']['start_date'] if params.present?
	 	end_date = params['lr']['end_date'] if params.present?
	 	service_provider_name = params['lr']['service_provider_id'].present? ? Company.find(params['lr']['service_provider_id']).try(:name) : @current_user&.company_name
	 	shipper_name = params['lr']['shipper_id'].present? ? Company.find(params['lr']['shipper_id']).try(:name) : @current_user&.company_name

  	_proc = Proc.new do |op, rec|
	    op[:builder].tag!('logo', @current_user&.company.try(:logo))
	    op[:builder].tag!('logo-small', @current_user&.company.try(:logo, :small))
	    op[:builder].tag!('service-provider-name', service_provider_name)
	    op[:builder].tag!('shipper-name', shipper_name)

	    op[:builder].tag!('request-type', @request.request&.humanize)
	    op[:builder].tag!('request-status', @request.status&.humanize)

	    op[:builder].tag!('date-type', date_type)
	    op[:builder].tag!('start-date', start_date)
	    op[:builder].tag!('end-date', end_date)
	    op[:builder].tag!('pod-url', pod_image_url)
  	end
  	methods = []
  	@request.to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'pod_zip_async_request')
  end

  def pod_image_url(pod_image_uri)
  	URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, pod_image_uri).to_s  if pod_image_uri.present? &&  ShipxConfig::CURRENT_HOST_NAME_HTTPS.present?
  end

  def in_service_provider(lr_params)
    return nil unless lr_params.present?
    service_provider_id = lr_params["service_provider_id"].presence
    return nil if service_provider_id.blank? 
    service_providers = @current_user.company.vendor_companies_for(service_provider_id, nil, nil)
    @request.errors.add(:base, "Unable to determine service provider") if service_providers&.size != 1
    service_providers.first
  end

  def get_lrs(params, company)
   	query = company.lrs.where(state: Lr::DELIVERED)
  	#sp login
    if params["lr"]["shipper_id"].present?
    	query = query.where("shipper_id = ? ", params["lr"]["shipper_id"].to_i) 
    else
    	#shipper login
    	query = query.where("shipper_id = ?", @current_user.try(:company).try(:id))
    end
    query = query.where("consignor_state = ?", params["lr"]["consignor_state"]) if params["lr"]["consignor_state"].present?
    query = query.where("consignee_state = ?", params["lr"]["consignee_state"]) if params["lr"]["consignee_state"].present?
    case params["lr"]["date_type"]
          when 'delivered_at' 
            from_delivered_at, to_delivered_at = get_delivered_at_range(params["lr"])
            query = query.where("delivered_at BETWEEN ? AND ?", from_delivered_at, to_delivered_at)
          when 'ready_for_pickup_at' 
          	from_ready_for_pickup_at, to_ready_for_pickup_at = get_ready_for_pickup_at_range(params["lr"])
          	query = query.where("ready_for_pickup_at BETWEEN ? AND ?", from_ready_for_pickup_at, to_ready_for_pickup_at) 
          else
            query = add_pod_recorded_time(query, params)
    end
    query = query.order('id ASC')
    lr_includes = [:provided_service, :events, :attachments, :consignor_address, :consignee_address]
    lr_includes += [{ secondary_transport_orders: [:provided_service, :events, :attachments] }]

    if params["page"].present? && params["page"].to_i > 0
      query = query.includes(lr_includes)
      lrs = query.paginate(page: params[:page].to_i, per_page: INTEGRATION_MAX_RECORDS).all
    else
      lr_ids = query.select(:id).map(&:id)
      lrs = Lr.where(id: lr_ids).order('id ASC').includes(lr_includes).all
    end
    lrs
  end

  

  def prepare_pods_zip(lrs, params)

   	user_code = @current_user&.company.try(:code).present? ? @current_user&.company&.code.to_s+"_" : " "
   	attachment_name = "#{user_code}pod_zip_#{params['lr']['date_type']}_#{params['lr']['start_date']}_#{params['lr']['end_date']}_#{Time.now.strftime('%Y%m%d%H%M%S')}.zip"
    begin
      zip_file_name = Rails.root.join('tmp', attachment_name)
      count_files_added_in_zip = PodsToZipHelper.add_pods_to_zip_file(lrs, zip_file_name)
      if count_files_added_in_zip <= 0
        @request.update_attributes!(:remarks => "#{count_files_added_in_zip} pods added", :status => AsyncRequest::STATUS_COMPLETED)
      else
        @request.update_attributes!(:remarks => "#{count_files_added_in_zip} pods added", :status => AsyncRequest::STATUS_POD_GENERATED)

        zip_file = File.open(zip_file_name)
        # delete existing pods.
        delete_pod_attachments
        attachment = @request.attachments.build(document_type: Attachment::POD_ZIP_DOCUMENT_TYPE, document: zip_file)
        if attachment.save!
          if SidekiqWorker.is_worker_active?(ConstructEmailAndSendWorker)
            Rails.logger.info("PodZipAsyncRequest---prepare_pods_zip---ConstructEmailAndSendWorker---#{@request&.id}")
            #ConstructEmailAndSendWorker.perform_async(@request.id, @current_user.id, params, user_code, attachment&.document_url)
            ConstructEmailAndSendWorker.perform_async(@request&.id, @current_user&.id, params, user_code, attachment&.document_url)
          else
            Rails.logger.info("PodZipAsyncRequest---prepare_pods_zip---DelayedJob---")
            send_later(:construct_email_and_send, @current_user, params, user_code, attachment&.document_url)
          end
        else
          @request.errors.add(:base ,"Error while creating pods zip. Please contact support")
        end
      end
    ensure
      File.delete(zip_file_name) if File.exist?(zip_file_name)
    end
  end


  def delete_pod_attachments
    @request.attachments.where(:document_type => Attachment::POD_ZIP_DOCUMENT_TYPE).destroy_all
  end

  def construct_email_and_send(current_user, params, user_code, attachment_uri)
  	_attachment = @request.attachments.where(:document_type => Attachment::POD_ZIP_DOCUMENT_TYPE).first if @request.attachments.present?
  	
  	emails = params["emails"].presence
		emails = emails.try(:split, ',').try(:flatten).presence || @current_user.try(:email)
  	
		date_type_str = params['lr']['date_type'].present? ? params['lr']['date_type'].try(:humanize) : "" 
		shipper_name = params['lr']['shipper_id'].present? ? Company.find(params['lr']['shipper_id']).try(:name) : current_user&.company&.name
		service_provider_name = params['lr']['service_provider_id'].present? ? Company.find(params['lr']['service_provider_id']).try(:name) : current_user&.company&.name
		
		_pod_image_url = pod_image_url(attachment_uri)
		companies = [current_user&.company_id].compact.uniq
		email_content = PdfHelper.generate_email_body(email_template, print_xml(params, _pod_image_url), companies)
		email_subject = "#{user_code}POD Zip file"
		NotificationMailer.mail_with_link_in_body( nil, emails, email_subject, email_content, _pod_image_url).deliver
  	@request.update_attributes!(:status => AsyncRequest::STATUS_COMPLETED)
  end

  def add_pod_recorded_time(query, params)
    from_pod_recorded_at, to_pod_recorded_at = get_pod_event_at_range(params["lr"])
    pod_recorded_at = convert_value(params["lr"]["pod_recorded_at"].presence || "", :datetime)
    exists_str = "exists (select '1' from events where event_type in (?)  AND eventable_type = ? AND eventable_id = transport_orders.id"
    exists_arr = [[Event::POD_COPY_RECEIVED, Event::EPOD_COPY_RECEIVED], 'TransportOrder']
    if from_pod_recorded_at.present? &&  to_pod_recorded_at.present?
      exists_str += " AND occurred_at BETWEEN ? AND ?"
      exists_arr << from_pod_recorded_at << to_pod_recorded_at
    elsif pod_recorded_at.present?
      exists_str = " AND occurred_at = ?"
      exists_arr << pod_recorded_at
    end
    exists_str += ")"
    query.where(exists_str, *exists_arr)
  end

  private
	  def get_pod_event_at_range(lr_params)
	  	return if lr_params.blank?
	    from_time = lr_params["from_pod_recorded_at"].presence || nil
	    to_time = lr_params["to_pod_recorded_at"].presence || nil
	    [convert_value(from_time, :datetime).try(:beginning_of_day),convert_value(to_time, :datetime).try(:end_of_day) ] 
	  end

	  def get_ready_for_pickup_at_range(lr_params)
	  	return if lr_params.blank?
	    from_time = lr_params["from_ready_for_pickup_at"].presence || nil
	    to_time = lr_params["to_ready_for_pickup_at"].presence || nil
	    [convert_value(from_time, :datetime).try(:beginning_of_day), convert_value(to_time, :datetime).try(:end_of_day) ] 
	  end

	  def get_delivered_at_range(lr_params)
	  	return if lr_params.blank?
	  	from_time = lr_params["from_delivered_at"].presence || nil
	    to_time = lr_params["to_delivered_at"].presence || nil
	    [convert_value(from_time, :datetime).try(:beginning_of_day), convert_value(to_time, :datetime).try(:end_of_day) ] 

	  end

	  def convert_value(data_string, dtype)
	  case dtype
	    when :boolean
	      if data_string.is_a?(String)
	        (data_string == "true") ? true : false #database has 0 or 1
	      else
	        data_string # In Json request, boolean may come as boolean instead of boolean string
	      end
	    when :date, :datetime, :time
	      Time.zone.parse(data_string) #input time should be in app server time zone IST
	    else
	      data_string
	  	end
	end

end