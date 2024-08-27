class AsyncRequestsController < ApplicationController
  before_filter :login_required
  
  # GET /async_requests
  # GET /async_requests.json
  def pods_zip_async_requests_index
    render layout: "application_react"
  end

  # GET /async_requests/1
  # GET /async_requests/1.json
  def pods_zip_async_request_show
    @id = params[:id]
    render layout: "application_react"
  end

  def pods_zip_async_request_form
    @user_type = current_user.company.is_a?(ServiceProvider) ? "service_provider" : current_user.company.is_a?(Shipper) ? "shipper" : nil
    @current_user_email = current_user.try(:email)
    render layout: "application_react"
  end

  def bulk_recompute_rate_async_requests_index
    @async_requests = AsyncRequest.where("creator_company_id = ? AND request = ?", current_company&.id, AsyncRequest::BULK_RECOMPUTE_RATE).order(' id desc' ).limit(30)
  end

  def bulk_recompute_rate_async_request_show
    @async_requests = AsyncRequest.find_by_id(params[:id])

    if @async_requests.present?
      params = ActiveSupport::JSON.decode(@async_requests.criteria)

      @contract = Contract.find_by_id(params["contract_id"]).presence
      @contract_type  = params["contract_type"].presence
      @cus_or_ven  = Company.find_by_id(params["cus_or_ven_id"]).presence
      @start_date = params["start_date"].presence
      @end_date = params["end_date"].presence
    end

    unless @async_requests
      flash[:notice] = "Sorry, no such Record found"
      redirect_to_referer_or_default bulk_recompute_rate_async_requests_index_async_requests_path
    end
  end

  
end
