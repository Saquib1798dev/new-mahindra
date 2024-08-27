class Integration::CitiesController < Integration::IntegrationsController
  before_action :authenticate_api_user
  before_action :validate_and_modify_params, only: [:manage, :list]
  before_action :validate_city_name, only: [:manage]
  before_action :only => [:manage] {|c| c.api_authorize_filter(:execute_city_manage_apis) }

  def manage
    name = params[:city][:name].strip
    state = params[:city][:state]

    city = City.where(name: name, state: state).last.presence || City.create(name: name, state: state)
    if city.id
      render_response(city.to_xml(:only=>{}, :methods=> [:id, :name, :state], :root=>'city'))
    else
      exception_message("Unable to create city")
    end
  end

  #Intentionally not adding authorization filter
  def list
    cities = City.where(state: params[:city][:state])
    cities = add_criteria_filter(City, params[:city].to_h.remove(:state), cities)
    xml_data = cities.first(INTEGRATION_MAX_RECORDS).to_xml(:only=>{}, :methods=> [:id, :name, :state], :root=>'cities')
    render_response(xml_data)  
  end

  def get_city_state_for_pin_code
    validate_pin_code
    pincode = params[:pincode].try(:to_s)
    city, state = PinCode.get_city_state_for(pincode)
    raise APIError.new(message: "Unable to find city and state with pincode", status: APIError::RecordInvalid, code: "API00040") if city.blank? || state.blank?
    data = {pincode: pincode , city: city, state: state }
    render_response(data.to_xml(:only=>{}, :methods=> [], :root=>'city'))
  end

 private

  def validate_and_modify_params
    city_params = params[:city] if params.present?
    exception_message("Invalid input") if city_params.blank?
    state = State.get_state_name(city_params[:state])
    state.blank? ? exception_message("Invalid state") : city_params[:state] = state
  end

  def validate_pin_code
    exception_message("Invalid Input") if params.blank?
    pincode = params[:pincode].try(:to_s)
    exception_message("Pin code is required") if pincode.blank?
    country_code = params[:country_code] 
    exception_message("Country code is required") if country_code.blank?
    exception_message("Invalid pincode for #{country_code}") if !TranstechHelper::valid_pin_code?(pincode, country_code)
  end
  
  def validate_city_name
    exception_message("City name is mandatory") if params[:city][:name].blank?
  end

  def exception_message(message)
    raise APIError.new(message: message, status: APIError::RecordInvalid, code: "API00014")
  end

end
