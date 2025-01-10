require 'json'
require 'net/http'
require 'uri'
class SSOIntegration
    def initialize(token)
        @access_token = token
        @env_check = AppRequestConcern.env_url_keyword
    end

    def sso_params
        @sso_params ||= defined?(SSO_INTEGRATION_PARAMS) && SSO_INTEGRATION_PARAMS[@env_check] || {}
    end

    def sso_base_url
        base_url = sso_params["base_url"]
        Rails.logger.warn("No base url specified for SSO") unless base_url.present?
        base_url
    end

    def check_token_api_url
        check_token_url = sso_params["check_token_url"]
        Rails.logger.warn("No Check Token Api url specified for SSO") unless check_token_url.present?
        check_token_url
    end

    def login_api_url
        login_url = sso_params["login_url"]
        Rails.logger.warn("No Login Api url specified for SSO") unless login_url.present?
        login_url
    end

    def logout_api_url
        logout_url = sso_params["logout_url"]
        Rails.logger.warn("No Logout Api url specified for SSO") unless logout_url.present?
        logout_url
    end

    def create_new_user_api_url
        new_user_url = sso_params["create_user_url"]
        Rails.logger.warn("No New User Api url specified for SSO") unless new_user_url.present?
        new_user_url
    end

    def update_user_api_url
        update_user_url = sso_params["update_user_url"]
        Rails.logger.warn("No Update User Api url specified for SSO") unless update_user_url.present?
        update_user_url
    end

    def update_group_url_api_url
        update_group_url = sso_params["add_remove_group_url"]
        Rails.logger.warn("No Update User Api url specified for SSO") unless update_group_url.present?
        update_group_url
    end

    def fetch_sso_token
        url = URI.parse(check_token_api_url)
        headers = { "Content-Type" => "application/x-www-form-urlencoded" }
        request_body = URI.encode_www_form(token: @access_token)
        begin
            response = make_post_request(url, request_body, headers)
            handle_response(response)
        rescue => e
            Rails.logger.error("Error while requesting SSO Token API: #{e.message}")
            raise ShipxException.new("Error while requesting SSO Token API", self)
        end
    end

    def revoke_token_api
        make_delete_request
    end

    private

    def make_post_request(url, request_body, headers)
        http = Net::HTTP.new(url.host, url.port)
        http.use_ssl = (url.scheme == "https")
        request = Net::HTTP::Post.new(url, headers)
        request.body = request_body

        http.request(request)
    end

    def make_delete_request
        if !logout_api_url.present?
            Rails.logger.error("SSO Logout API Url is not present, Please check sso_params file.")
            raise ShipxException.new("SSO Logout API Url is not present.", self)
            return
        end
        url = URI.parse("#{logout_api_url}/#{@access_token}")
        headers = { "Content-Type" => "application/x-www-form-urlencoded" }
        http = Net::HTTP.new(url.host, url.port)
        http.use_ssl = (url.scheme == "https")

        request = Net::HTTP::Delete.new(url, headers)
        response = http.request(request)

        if response.code.to_i == 204
            Rails.logger.info("Token successfully revoked")
        else
            Rails.logger.error("Error revoking token: #{response.body}")
            raise ShipxException.new("Failed to revoke token: #{response.body}", self)
        end
    end

    def handle_response(response)
        if response.code.to_i == 200
          result = JSON.parse(response.body)
          return result["error"].present? ? nil : result
        else
          Rails.logger.error("SSO Token API Error: #{response.body}")
          raise ShipxException.new("Error while requesting SSO Token API: #{response.body}", self)
        end
    end
end

class SSOIntegration::UserApi
    def initialize(user, access_token)
        @user = user
        @access_token = access_token
        @env_check = AppRequestConcern.env_url_keyword
        @sso = SSOIntegration.new(@access_token)
        @api_key = get_admin_token
    end

    def transmit_new_user
        return unless validate_email_for_sso
        url = URI.parse(@sso.create_new_user_api_url)
        raise ShipxException.new("SSO Integration: admin key is blank/invalid.", self) unless @api_key.present?
        headers = {"Authorization": "Bearer #{@api_key}", "Content-Type" =>  "application/json"}
        request_body = request_user_json(@user)
        begin
            response = make_post_request(url, request_body, headers)
        rescue => e
            Rails.logger.info("SSO Integration::: error => #{e.backtrace}")
            raise ShipxException.new("SSO Integration: Create User Api Error while requesting API.", self)
        end
        result = response.body ? JSON.parse(response.body) : {}
        if response.code.to_i != 200 || !result["status"] == "FAILURE"
            Rails.logger.info("### ### SSO Api ::::::User id: #{@user.id} :: Error => #{response.try(:body)}") if response.present?
            @user.generate_user_event({event_type: Event::GENERAL, description: "SSO account creation failed. #{result["errorMessage"] if result["errorMessage"].present?}" })
        else
            result = JSON.parse(response.body)
            Rails.logger.info("### SSO Api ::::::User id: #{@user.id} Response Body => #{result}") if result.present?
            @user.generate_user_event({event_type: Event::GENERAL, description: result["response"].is_a?(String) ? "SSO:- #{result["response"]}" : "SSO account created successfully." })
        end
    end

    def trigger_failed_sso_account
        transmit_new_user
    end

    def transmit_remove_group_from_sso
        return unless validate_email_for_sso
        params = {
          groupCn: get_user_permission_category(@user),
          groupOu: "logifreight",
          userCn: @user.email
        }
        url = URI.parse(@sso.update_group_url_api_url)
        url.query = URI.encode_www_form(params)
        raise ShipxException.new("SSO Integration: admin key is blank/invalid.", self) unless @api_key.present?
        headers = {"Authorization": "Bearer #{@api_key}", "Content-Type" => "application/x-www-form-urlencoded"}
        begin
            response = make_delete_request(url, headers)
            result = response.body ? JSON.parse(response.body) : {}
            if response.code.to_i != 200 || result["status"] == "FAILURE"
              return true if result["errorMessage"].include?("No user found")
              raise ShipxException.new("SSO API Error: #{result["errorMessage"]}", self)
            end

            Rails.logger.info("### SSO API transmit_remove_group_from_sso Response: #{result}") if result.present?
            @user.generate_user_event({ event_type: Event::GENERAL, description: "SSO account deactivated successfully." })
            true
        rescue => e
            Rails.logger.error("Error in transmit_remove_group_from_sso API: #{e.message}")
            raise ShipxException.new("SSO: #{e.message}", self)
        end
    end

    def transmit_add_group_to_sso
        return unless validate_email_for_sso
        params = {
          groupCn: get_user_permission_category(@user),
          groupOu: "logifreight",
          userCn: @user.email
        }
        url = URI.parse(@sso.update_group_url_api_url)
        request_body = URI.encode_www_form(params)
        raise ShipxException.new("SSO Integration: admin key is blank/invalid.", self) unless @api_key.present?
        headers = {"Authorization": "Bearer #{@api_key}", "Content-Type" => "application/x-www-form-urlencoded"}
        begin
            response = make_put_request(url, request_body, headers)
            result = response.body ? JSON.parse(response.body) : {}
            if response.code.to_i != 200 || result["status"] == "FAILURE"
              return true if result["errorMessage"].include?("No user found")
              raise ShipxException.new("SSO API Error: #{result["errorMessage"]}", self)
            end

            Rails.logger.info("### SSO API transmit_add_group_to_sso Response: #{result}") if result.present?
            @user.generate_user_event({ event_type: Event::GENERAL, description: "SSO account activated successfully." })
            true
        rescue => e
            Rails.logger.error("Error in transmit_add_group_to_sso API: #{e.message}")
            raise ShipxException.new("SSO: #{e.message}", self)
        end
    end

    def transmit_delete_user
    end

    def make_post_request(url, request_body, headers)
        http = Net::HTTP.new(url.host, url.port)
        http.use_ssl = (url.scheme == "https")
        request = Net::HTTP::Post.new(url, headers)
        request.body = request_body

        http.request(request)
    end

    def make_put_request(url, request_body, headers)
        http = Net::HTTP.new(url.host, url.port)
        http.use_ssl = (url.scheme == "https")
        request = Net::HTTP::Put.new(url, headers)
        request.body = request_body

        http.request(request)
    end

    def make_delete_request(url, headers)
        http = Net::HTTP.new(url.host, url.port)
        http.use_ssl = (url.scheme == "https")
        request = Net::HTTP::Delete.new(url, headers)

        http.request(request)
    end

    def request_user_json(user)
        request_json = {}
        request_json[:name] = user.email
        request_json[:firstName], request_json[:lastName] = get_first_last_name(user)
        request_json[:ou] = "mll-users"
        request_json[:employeeCode] = generate_employee_code(user)
        # request_json[:designation] = nil
        # request_json[:contactNumber] = user.mobile_number && user.mobile_number.length == 10 ? user.mobile_number : "9999999999"
        request_json[:groups] = ["logifreight"]
        request_json[:permissions] = get_user_permission_category(user)

        return request_json.to_json
    end

    def get_first_last_name(user)
        a = user&.name
        if a.present? && a.include?(" ")
            fullname = a.split(" ")

            firstName = fullname[0]
            lastName = fullname[1..fullname.length].join("")
            lastName = "MLL" unless lastName.present?
            return [firstName, lastName]
        else
            return [user.email.split("@").first, "MLL"]
        end
    end

    def generate_employee_code(user)
        return user.login.present? ? user.login : "LF_" + user.id.to_s
    end

    def get_user_permission_category(user)
        shipx_customers_ids = ShipxCustomer.all.map(&:company_id).push(1)
        u_company = user.company
        return unless u_company.present?
        if user.privilege_group_id == 0 && shipx_customers_ids.include?(u_company.id)
            return ["app_user"]
        else
            return !shipx_customers_ids.include?(u_company.id) ? ["BA"] : ["OPS"]
        end
    end

    def get_admin_token
        url = URI.parse(@sso.login_api_url)
        request_body = {client_id: "logifreight", username: @sso.sso_params["admin_email"], grant_type: "password", password: @sso.sso_params["password"]}
        headers = {"Content-Type": "application/x-www-form-urlencoded"}
        begin
            response = make_post_request(url, URI.encode_www_form(request_body), headers)
        rescue => e
            Rails.logger.info("SSO Integration::: error => #{e.backtrace}")
            raise ShipxException.new("SSO Integration: Get Admin Token Api error while requesting API.", self)
        end
        if response.code.to_i == 200
            response_hash = JSON.parse(response.body).to_h.presence || {}
            response_hash["response"]["access_token"]
        else
            Rails.logger.warn("### ### SSO ADMIN Token Api :::::: :: Error => #{response.try(:body)}") if response.present?
            raise ShipxException.new("SSO Integration: Get Admin Token Api error in response.", self)
        end
    end

    def create_general_event(description)
        @user.generate_user_event({event_type: Event::GENERAL, description:description})
    end

    def validate_email_for_sso
        unless @user.email.present?
            create_general_event("SSO Integration: Blank email id.")
            return false
        end
        return true
    end
end