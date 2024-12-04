class Integration::GeolocationsController < Integration::IntegrationsController 
  before_action :authenticate_api_user
  #ssl_required  :track

  def track
    tracking_impl_klass = params[:track_type] == "lr" ? ptl_tracking_impl_klass : gps_impl_klass
    raise APIError.new(message: "Unknown source", status: APIError::RecordInvalid, code: "API00021") unless tracking_impl_klass.present?
    params[:user] = current_user
    tracking_impl_klass.new(current_company).record_location(params)

    respond_to do |format|
      if tracking_impl_klass.to_s == "InfotrackGpsIntegration"
        format.json { render json: { success: success_message }.as_json }
      else
	format.json { render json: { success: success_message }.as_json }
        format.xml  { render xml: success_message.to_xml(root: :success) }
	format.any  { render json: { success: success_message }.as_json }
      end
    end
  end

  private 

  def success_message
    { message: "succesfully recorded geolocation" }
  end

  def gps_impl_klass
    @gps_impl_klass ||= current_company.try(:gps_integration_impl)
  end

  def ptl_tracking_impl_klass
    @ptl_tracking_impl_klass ||= current_company.try(:ptl_tracking_integration_impl)
  end

  def current_company
    current_user.try(:employed_by)
  end

end
