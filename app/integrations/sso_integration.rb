require 'json'
require 'net/http'
require 'uri'
class SSOIntegration
	def initialize(token, env_check=false)
		@access_token = token
		@env_check = env_check
	end

	def sso_params
		if @env_check
			@sso_params ||= defined?(SSO_INTEGRATION_PARAMS) && SSO_INTEGRATION_PARAMS["development_env"] || {}
		else
			@sso_params ||= defined?(SSO_INTEGRATION_PARAMS) && SSO_INTEGRATION_PARAMS[Rails.env] || {}
		end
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