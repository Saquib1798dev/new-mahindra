class Uiapi::AsyncRequestsController < Uiapi::UiapisController
  
  before_action :only => [:pods_zip_async_requests_index, :pods_zip_async_request_show] {|c| c.authorize_filter(:can_generate_pods_zip) }
  before_action :only => [:pods_zip_request] {|c| c.authorize_filter(:can_generate_pods_zip) }
  
  before_action :get_date_range_types, :only => [:get_shippers_or_service_providers]
  before_action :get_date_types, :only =>[:get_shippers_or_service_providers]
  
  def pods_zip_async_requests_index
   async_requests = AsyncRequest.where("creator_company_id = ? AND request = ?", current_company&.id, AsyncRequest::GENERATE_POD_ZIP).order(' id desc' ).limit(30)
   retrn = async_requests.map do |req|
      req_hash = req.as_json(only: [:id, :request, :remarks, :status, :created_at], methods: [:pod_zip_attachment_url, :pod_zip_attachment_name, :humanize_status])
      req_hash['async_request'][:created_at_str] = formatted_date2(req.created_at, true)
      req_hash['async_request'][:requester] = User.find(req.creator_id)&.name
      req_hash
    end
   respond_to do |format|
      format.json {render json: retrn }
    end
  end

  def pods_zip_async_request_show
    async_request = AsyncRequest.where("id = ? AND creator_company_id = ? ", params[:id], current_company&.id).first
    respond_to do |format|
      if async_request.present?
        retrn = async_request.as_json(only: [:id, :request, :remarks, :status, :created_at], methods: [:pod_zip_attachment_url, :pod_zip_attachment_name, :criteria_json])
        retrn['async_request'][:created_at_str] = formatted_date2(async_request.created_at, true)
        retrn['async_request'][:shipper_name] = async_request.shipper_name(current_user)
        retrn['async_request'][:service_provider_name] = async_request.service_provider_name(current_user)
        format.json {render json: retrn}
      else
        format.json {render json: {} }
      end
    end
    
  end

  def get_shippers_or_service_providers
    if current_user&.company.is_a?(ServiceProvider)
      companies = current_user&.company&.primary_customers.select('companies.id, companies.code, companies.name').map{|c| {company: {id: c&.id, name: c&.code.present? ? "#{c&.name}(#{c&.code})" : c&.name}} }
    elsif current_user&.company.is_a?(Shipper)
      companies = current_user&.company&.vendors.select('companies.id, companies.code, companies.name').map{|c| {company: {id: c&.id, name: c&.code.present? ? "#{c&.name}(#{c&.code})" : c&.name}} }
    end
    state_list = State.states_for(current_user&.company&.country_codes)
    if companies.present?
       render json: {companies: companies, date_types: @date_types, date_range_types: @date_range_types, consignor_states: state_list, consignee_states: state_list}
    else
       render json: {companies: [], date_types: @date_types, date_range_types: @date_range_types, consignor_states: state_list, consignee_states: state_list}
    end 
  end

  def pods_zip_request
    validate_request(params)

    if !current_user.has_privilege?('can_generate_pods_zip')
      raise APIError.new(message: "You do not have permission to perform this action", status: APIError::RecordNotFound)
    else
      @date_range_type = params[:lr][:date_range_type]
      @start_date = params[:lr][:start_date]
      @end_date = params[:lr][:end_date]
      @start_date, @end_date = ReportRecord.send(:get_date_range, @date_range_type, @start_date, @end_date)
      #adding the date type criteria
      case params[:lr][:date_type] 
        when 'ready_for_pickup_at'
          params[:lr][:from_ready_for_pickup_at] = @start_date
          params[:lr][:to_ready_for_pickup_at] = @end_date
        when 'pod_recorded_at'
          params[:lr][:from_pod_recorded_at] = @start_date
          params[:lr][:to_pod_recorded_at] = @end_date
        else
          params[:lr][:from_delivered_at] = @start_date
          params[:lr][:to_delivered_at] = @end_date
      end
      #resetting params start and end date
      params[:lr][:start_date] = @start_date
      params[:lr][:end_date] = @end_date
            
      validate_service_provider(params[:lr])  
      validate_date_range(params[:lr])   

      @async_request = AsyncRequest.new(:criteria => ActiveSupport::JSON.encode(params), :request => "Generate Pod Zip",
                                                   :creator_company_id => current_company.try(:id), :creator_id => current_user&.id, :updater_id => current_user&.id,
                                                  :remarks => "", :status => AsyncRequest::STATUS_INITIAL)
      respond_to do |format|
        if @async_request.save!
          format.json {render json: {response: {message: "Request submitted for processing. Please check status after some time." } } }
          if SidekiqWorker.is_worker_active?(AsyncRequestWorker) 
            Rails.logger.info("after the statement-AsyncRequestWorker-xxxx")
            AsyncRequestWorker.perform_in(7.seconds, @async_request.id, current_user.id)
          else
            Rails.logger.info("delayed job for async process and not sidekiq")
            @async_request.send_later(:process_request, current_user)
          end
          
        else
          format.json {render json: {exception: {message: "Could not process request. Please contact support or try again later."}}, status: :unprocessable_entity}
        end
      end
    end
  end

  private

  def get_date_range_types
    @date_range_types = DATE_RANGE_OPTIONS_NOT_FUTURE
  end

  def get_date_types
    @date_types = ["ready_for_pickup_at", "delivered_at", "pod_recorded_at"]
  end

  def validate_service_provider(lr_params)
    return unless lr_params.present?
    service_provider_id = lr_params[:service_provider_id].presence
    return if service_provider_id.blank? 
    service_providers = current_user.company.vendor_companies_for(service_provider_id, nil, nil)
    raise APIError.new(message: "Unable to determine service provider", status: APIError::RecordInvalid, code: "API00052") if service_providers&.size != 1
  end

  def validate_request(params)
    if params[:lr].blank? 
      raise APIError.new(message: "Incorrect parameters", status: APIError::RecordInvalid, code: "API00052")
    end

    if current_company.is_a?(ServiceProvider)
      raise APIError.new(message: "Shipper is Mandatory", status: APIError::RecordInvalid) if params[:lr][:shipper_id].blank? && params[:lr][:shipper_code].blank?
    else
      raise APIError.new(message: "Service Provider is Mandatory", status: APIError::RecordInvalid) if params[:lr][:service_provider_id].blank? && params[:lr][:service_provider_code].blank?
    end
  end

  def validate_date_range(lr_params)
    
   from_time, to_time = get_pod_event_date_range(lr_params).compact.presence
   if (from_time.present? && to_time.blank?) || (from_time.blank? && to_time.present?)
      raise APIError.new(message: "Please enter valid Date Range", status: APIError::RecordInvalid)
    end
    if from_time.present? && to_time.present? && (to_time.to_date - from_time.to_date).to_i > REPORT_DATE_RANGE
      raise APIError.new(message: "Date Range should not have a difference of more than 31 days", status: APIError::RecordInvalid)
    end
  end

  def get_pod_event_date_range(lr_params)
    return if lr_params.blank?
    from_time = lr_params[:start_date].presence || nil
    to_time = lr_params[:end_date].presence || nil
    [from_time.try(:beginning_of_day) || convert_value("", :datetime), to_time.try(:end_of_day) || convert_value("", :datetime) ] 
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