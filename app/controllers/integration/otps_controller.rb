class Integration::OtpsController < Integration::IntegrationsController
  before_filter :authenticate_api_user

  def request_otp
    Otp.transaction do
      mobile_number = TranstechHelper.normalize_phone(params[:mobile_number])
      remote_ip_address = self.request.remote_ip
      driver = Driver.get_driver(mobile_number)

      raise APIError.new(message: "Mobile number parameter missing", status: APIError::RecordInvalid, code: "API00020") if params[:mobile_number].blank?
      raise APIError.new(message: "Driver with the input mobile number not found", status: APIError::RecordInvalid, code: "API00021") if driver.blank?

      otp = Otp.manage_otp(driver, mobile_number, remote_ip_address)
      respond_to do |format|
        format.xml  { render xml: success_message.to_xml(root: :success) }
        format.json { render json: { success: success_message }.as_json }
      end
    end
  end 

  def verify_otp
    mobile_number = TranstechHelper.normalize_phone(params[:mobile_number])
    driver = Driver.get_driver(mobile_number)
    otp_value = params['otp']

    raise APIError.new(message: "Mobile number parameter missing", status: APIError::RecordInvalid, code: "API00020") if params[:mobile_number].blank?
    raise APIError.new(message: "Driver with the input mobile number not found", status: APIError::RecordInvalid, code: "API00021") if driver.blank?
    raise APIError.new(message: "OTP to be verified cannot be blank", status: APIError::RecordInvalid, code: "API00021") if otp_value.blank?

    otp = Otp.verify_otp_input(mobile_number, driver, otp_value)

    raise APIError.new(message: "OTP invalid / expired", status: APIError::RecordInvalid, code: "API00022") if otp.blank?
    respond_to do |format|
      format.xml  { render xml: success_message.to_xml(root: :success) }
      format.json { render json: { success: success_message }.as_json }
    end
  end

  private 

  def success_message
    { message: "Success!!" }
  end

end
