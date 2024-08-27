class Uiapi::UiapisController < DesktopController

  before_filter :cors_preflight_check
  after_filter :cors_set_access_control_headers
  around_filter :handle_exceptions
  skip_before_filter :verify_authenticity_token
  
  protected

  def access_denied
    respond_to do |format|
      format.json {render json: {exception: {message: "Session Expired" }}, status: 401}
    end
  end

  private

  def handle_exceptions
    yield
    rescue => e
      wrapper = APIExceptionWrapper.new(e)
      respond_to do |format|
        cors_set_access_control_headers
        format.json { render json: wrapper.json, status: wrapper.status }
      end
  end

  def cors_set_access_control_headers
    headers['Access-Control-Allow-Origin'] = '*'
    headers['Access-Control-Allow-Methods'] = 'POST, GET, OPTIONS'
    headers['Access-Control-Allow-Headers'] = '*'
    headers['Access-Control-Request-Method'] = '*'
    headers['Access-Control-Max-Age'] = "1728000"
  end

  def cors_preflight_check
    if request.method == 'OPTIONS'
      headers['Access-Control-Allow-Origin'] = '*'
      headers['Access-Control-Allow-Methods'] = 'POST, GET, OPTIONS'
      headers['Access-Control-Allow-Headers'] = 'Origin, X-Requested-With, Content-Type, Accept, Authorization, X-ShipX-API-Key'
      headers['Access-Control-Max-Age'] = '1728000'
      headers['Access-Control-Request-Method'] = '*'
      render :text => '', :content_type => 'text/plain'
    end
  end

end
