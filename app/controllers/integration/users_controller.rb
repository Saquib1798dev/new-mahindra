class Integration::UsersController < Integration::IntegrationsController 
  before_action :authenticate_api_user, except: [:login, :authenticate, :reset_password_by_email, :reset_password,
                                                 :getODANSLRegionPincodes]
  #ssl_required :login

  USER_INCLUDE_TOKEN_LIST = [:login, :name, :email, :company_id, :company_name, :company_code, :facility_id, :facility_ids]

  def login
    user = validate_user(params[:user])
    raise APIError.new(message: "Authentication failed", status: APIError::RecordNotFound, code: "AUTH0001") unless user
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('facility_print_name', rec.facility&.print_name )
      op[:builder].tag!('facility_name', rec.facility&.name )
      op[:builder].tag!('facility_code', rec.facility&.code )
      op[:builder].tag!('facility_id', rec.facility&.id )
    end
    xml_data = user.to_xml(only: [:id, :login, :email, :api_key, :company_id, :name, :mobile_number], methods: [:company_name, :company_code, :mobile_label_printer_code, :is_driver, :company_website, :docket_numbers_to_generate, :docket_number_generation_trigger_level],  procs: _proc)

    #render_response(xml_data)
    respond_to do |format|
      format.xml  { render :xml => apply_template(xml_data) }
      format.json  { render json: Hash.from_xml(xml_data).to_json }
    end

  end

  def user_details
    if params[:user].blank? || !params[:user].to_h.is_a?(Hash)
      raise APIError.new(message: "Invalid input", status: APIError::RecordInvalid, code: "API00015")
    end
    users = get_users_list(params["user"])
    _proc = Proc.new do |op, rec|
      rec.facilities.to_xml(builder: op[:builder], skip_instruct: true, only: [:id, :name, :code, :city, :state])
      rec.linked_users.to_xml(builder: op[:builder], skip_instruct: true, only: [:id, :login, :email, :api_key, :company_id, :name, :mobile_number, :designation, :landline_number, :reference_1, :privilege_group_name, :notify_by_email, :notify_by_sms, :api_enabled?], methods: [:company_name, :company_code, :mobile_label_printer_code, :is_driver, :company_website, :password_expire_date], include: {facilities: {only: [:id, :name, :code, :city, :state]}}, root: 'linked-users') if rec.linked_users.present?
      f_ids = rec.facility_ids
      subquery = CompanyRelationship.where(is_primary_customer: 1).pluck(:vendor_id).uniq
      c_ids = Facility.where(inventory_facility_id: f_ids).pluck(:company_id).uniq
      c_ids = Company.where(id: c_ids, type: "Shipper").pluck(:id)
      c_ids = c_ids & subquery
      company_info_list = c_ids.map do |c|
        cp = Company.where(id: c).first
        [cp.id, cp.name, cp.code] if cp
      end.compact

      op[:builder].company_info_list do |xml|
        company_info_list.each do |info|
          xml.company_info do
            xml.company_id info[0]
            xml.company_name info[1]
            xml.company_code info[2]
          end
        end
      end
    end
    xml_data = users.to_xml(only: [:id, :login, :email, :api_key, :company_id, :name, :mobile_number, :designation, :landline_number, :reference_1, :privilege_group_name, :notify_by_email, :notify_by_sms, :api_enabled?], methods: [:company_name, :company_code, :mobile_label_printer_code, :is_driver, :company_website, :password_expire_date],  procs: _proc)
    #render_response(xml_data)
    respond_to do |format|
      format.xml  { render :xml => apply_template(xml_data) }
      format.json  { render json: Hash.from_xml(xml_data).to_json }
    end
  end

  def user_privileges
    data = {privileges: current_user&.user_privilege_symbols}
    respond_to do |format|
      format.xml { render :xml => apply_template(data.to_xml) }
      format.json {render json: data }
    end
  end

  def get_label_print_template
    raise APIError.new(message: "Invalid template name", status: APIError::RecordInvalid, code: "API00030") unless params[:label_print_template_name].present?
    data = { label_print_template: current_user&.label_print_template(params[:label_print_template_name], [current_user&.company_id])}
    raise APIError.new(message: "Template not found", status: APIError::RecordNotFound, code: "API00002") unless data.present?
    respond_to do |format|
      format.xml { render :xml => apply_template(data.to_xml) }
      format.json { render json: data }
    end
  end

  def docket_numbers
    validate_docket_numbers_params(params[:docket]) if params[:docket].present?
    dockets = current_user&.generate_docket_numbers(params[:docket])
    data = {dockets: dockets}
    respond_to do |format|
      format.xml { render :xml => apply_template(data.to_xml) }
      format.json { render json: data }
    end
  end
  
  def getODANSLRegionPincodes
    respond_to do |format|
      format.json { render json: current_company.oda_nsl_region_hash.as_json }
      format.xml  { render xml: current_company.oda_nsl_region_hash.to_xml }
    end
  end

  def authenticate
    raise APIError.new(message: "Invalid format", status: APIError::RecordInvalid, code: "API00002") unless params[:user].present? && params[:user][:token].present?

    user = User.find_by_current_user_token(params[:user][:token])
    raise APIError.new(message: "Session expired or invalid user", status: APIError::RecordNotFound, code: "API00002") unless user.present?
    respond_to do |format|
      format.xml  { render :xml => apply_template(user.to_xml(:dasherize => false,only:{}, methods: USER_INCLUDE_TOKEN_LIST)) }
      format.json  { render json: user.as_json(only:{}, methods: USER_INCLUDE_TOKEN_LIST) }
    end
  end

  def reset_password
    login_or_email_id = params[:user][:login] || params[:user][:email] if params[:user].present?
    login_or_email_id = params[:login] || params[:email] unless login_or_email_id.present?
    raise APIError.new(message: "Invalid Format", status: APIError::RecordNotFound, code: "API00002") unless login_or_email_id.present?
    user = User.find_by_login_or_email(login_or_email_id)
    raise  APIError.new(message: "Your account is still waiting for approval.", status: APIError::RecordNotFound, code: "API00002") unless (user.is_tt? || user.employed_by.active? || user.employed_by.created? || user.mobile_number.present?)
    otp_value = params[:otp]
    if otp_value.present?
      raise APIError.new(message: "Invalid or Expired OTP", status: APIError::RecordNotFound, code: "API20001") unless Otp.verify_otp_input(user.mobile_number, user, otp_value, 'PASSWORD_RESET')
      new_password = params[:user][:password]
      raise APIError.new(message: "Invalid format", status: APIError::RecordNotFound, code: "API00002") unless new_password.present?
      attrs = {password:  new_password }
      raise APIError.new(message: "Unable to Change Password", status: APIError::RecordNotFound, code: "API00002") unless user.update_attributes(attrs) && user.errors.empty?
      data = {status: 200, message: "Password Updated Successfully"}
      respond_to do |format|
        format.xml { render :xml => apply_template(data.to_xml) }
        format.json { render json: data }
      end
    else
      #TODO  Need to restrict otp request per user and per ip.
      raise APIError.new(message: "No phone number available to user. Please reach out to administrator to reset password", status: APIError::RecordNotFound, code: "API00002") unless user.mobile_number.present?
      Otp.manage_otp(user, user.mobile_number, self.request.remote_ip, 'reset_password_otp_template', 6, 'PASSWORD_RESET')
      data = {status: 200, message: "OTP sent to #{TranstechHelper.obscure_normalized_phone(TranstechHelper.normalize_phone(user.mobile_number, true))}. It will be valid for 30 minutes"}
      respond_to do |format|
        format.xml { render :xml => apply_template(data.to_xml) }
        format.json { render json: data }
      end
    end
  end

  def reset_password_by_email
    raise APIError.new(message: "Invalid Format", status: APIError::RecordNotFound, code: "API00002") unless params[:email]
    user = User.find_by_email(params[:email])
    raise APIError.new(message: "No account with this email found", status: APIError::RecordNotFound, code: "API00002") unless user    
    raise APIError.new(message: "Your account is still waiting for approval.", status: APIError::RecordNotFound, code: "API00002") unless (user.is_tt? || user.employed_by.active? || user.employed_by.created?) && user.send_reset_password_by_email
     
    xml_data = {status: 200, message: "Your password has been reset. Please check your email."}.to_xml
    respond_to do |format|
      format.xml  { render :xml => apply_template(xml_data) }
      format.json  { render json: Hash.from_xml(xml_data).to_json }
    end
  end

  def change_password
    raise APIError.new(message: "Invalid Format", status: APIError::RecordNotFound, code: "API00002") if params[:user].blank? || params[:user][:password].blank?
    attrs = params[:user].select { |key, value| ["password", "password_confirmation"].include?(key) }
    raise APIError.new(message: "Unable to Change Password", status: APIError::RecordNotFound, code: "API00002") unless current_user.update_attributes(attrs) && current_user.errors.empty?
      
    xml_data = current_user.to_xml(only: [:id, :login, :email, :api_key, :company_id, :name], methods: [:company_name, :company_code])
    respond_to do |format|
      format.xml  { render :xml => apply_template(xml_data) }
      format.json  { render json: Hash.from_xml(xml_data).to_json }
    end
  end

  private
    def validate_user(user_hash)
      return nil if user_hash.blank?
      login = user_hash[:login].presence || user_hash[:email].presence
      password = user_hash[:password].presence
      user = User.authenticate(login, password) if login && password
      return user if user.present? && !user.suspended_or_rejected? && user.api_key.present? && !user.is_disabled?
    end

    def get_users_list(user_params)
      company = current_user.try(:company)
      users = company.present? ? User.where(company_id: [company.try(:id), company.try(:customer_ids), company.try(:vendor_ids)].flatten.compact) : User
      str = []
      str << "email = '#{user_params["email"]}'" if user_params["email"].present?
      str << "name = '#{user_params["name"]}'" if user_params["name"].present?
      str << "login = '#{user_params["login"]}'" if user_params["login"].present?
      str << "mobile_number = #{user_params["mobile_number"]}" if user_params["mobile_number"].present?
      users = (str.present? ? users.where(str.join(" OR ")) : users).limit(10)
    end

    def validate_docket_numbers_params(docket_hash)
      return unless docket_hash.present?  
      raise APIError.new(message: "Invalid Pickup Branch", status: APIError::RecordInvalid, code: "API00202") if docket_hash[:pickup_branch_id].present? && !current_user.subscribed_facilities.map(&:id).include?(docket_hash[:pickup_branch_id].try(:to_i)) 
      #Few more checks such as consignor facilty id, shipper id, etc can be done here if required
    end
end
