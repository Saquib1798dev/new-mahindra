class Uiapi::ReprocessableApiRequestsController < Uiapi::UiapisController
  
  before_filter :only => [:show, :index, :process] {|c| c.authorize_filter(:manage_reprocessable_api_requests) }

  def index
    requests = current_company.reprocessable_api_requests.where(state: ReprocessableApiRequest::STATES_FOR_REPROCESSING).order(' id desc' ).limit(30)
    retrn = requests.map do |req|
      req_hash = req.as_json(only: [:id, :controller_class, :action_name, :last_response_code, :state, :created_at], methods: [:reprocessed_by_user_name])
      req_hash['reprocessable_api_request'][:created_at_str] = formatted_date2(req.created_at, true)
      req_hash
    end
    respond_to do |format|
      format.json {render json: retrn }
    end

  end

  def search
    requests = current_company.reprocessable_api_requests.where(state: ReprocessableApiRequest::STATES_FOR_REPROCESSING)
    requests = requests.where("last_params like ? OR last_response like ?", "%#{params[:q]}%", "%#{params[:q]}%") if params[:q].to_s.size > 3
    requests = requests.order(' id desc' ).limit(30)
    retrn = requests.map do |req|
      req_hash = req.as_json(only: [:id, :controller_class, :action_name, :last_response_code, :state, :created_at], methods: [:reprocessed_by_user_name])
      req_hash['reprocessable_api_request'][:created_at_str] = formatted_date2(req.created_at, true)
      req_hash
    end
    respond_to do |format|
      format.json {render json: retrn }
    end

  end

  def show
    request = current_company.reprocessable_api_requests.where(id: params[:id]).first
    respond_to do |format|
      if request.present?
        retrn = request.as_json(only: [:id, :controller_class, :action_name, :last_response_code, :state, :last_params, :last_response, :created_at], methods: [:reprocessed_by_user_name] )
        retrn['reprocessable_api_request'][:created_at_str] = formatted_date2(request.created_at, true)
        format.json {render json: retrn}
      else
        format.json {render json: {} }
      end
    end
  end

  def reprocess
    request = current_company.reprocessable_api_requests.where(id: params[:id]).first
    raise APIError.new(message: "Invalid Request", status: APIError::RecordInvalid, code: "API000002") unless request.present?
    begin
      JSON.parse(params[:params])
    rescue
      raise APIError.new(message: "Unable to parse params as json. Please check if it is valid json", status: APIError::RecordInvalid )
    end
    modified_params = params[:params]
    respond_to do |format|
      if request.reprocess!(modified_params, current_user.id)
        request.reload
        retrn = request.as_json(only: [:id, :controller_class, :action_name, :last_response_code, :state, :last_params, :last_response, :created_at], methods: [:reprocessed_by_user_name] )
        retrn['reprocessable_api_request'][:created_at_str] = formatted_date2(request.created_at, true)
        format.json {render json: retrn}
      else
        raise APIError.new(message: "Unable to Process Request", status: APIError::RecordInvalid, code: "API000002")
      end
    end
  end

end
