class Uiapi::UsersController < Uiapi::UiapisController
  
  def profile
  
    respond_to do |format|
      format.json {render json: {login: current_user.login, privileges: current_user.user_privilege_symbols, company_id: current_company.id,
                                country_code: current_user.country_code_from_facility, currency_code: current_user.currency_code,
                                login_company_details: user_company_details
                                } }
    end
  end

  def user_company_details
    _company = current_company.shipx_customer
    is_shipx_customer = current_company.shipx_customer?
    is_customer = !current_company.shipx_customer? && _company&.primary_customer?(current_company).present?
    is_vendor = !current_company.shipx_customer? && !is_customer && _company.vendor?(current_company)
    {is_shipx_customer_login: is_shipx_customer, is_vendor_login: is_vendor, is_customer_login: is_customer } 
    
  end

end
