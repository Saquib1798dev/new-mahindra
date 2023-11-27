class UlipIntegration

  require 'net/http'
  require 'uri'

  class << self
    def ulip_params
      return @ulip_params if @ulip_params
      begin
        _params = YAML.load_file('app/custom_extensions/ulip_params.yml')
      rescue
        puts("########## Unable to load ulip config")
        Rails.logger.info("########## Unable to load ulip config")
        _params = Hash.new
      end
      @ulip_params = _params[:ulip]
      Rails.logger.warn("ULIP: No url specified") unless @ulip_params.present?
      @ulip_params
    end

    def url(type)
      if type.present?
        type = type.to_sym
        @url ||= ulip_params[type][:url]
        Rails.logger.warn("ULIP: No url specified for created") unless @url.present?
        @url
      end
    end

    def api_key
      @api_key ||= ulip_params[:vahan][:api_key]
      Rails.logger.warn("ULIP: No auth token specified") unless @api_key.present?
      @api_key
    end
  end

  def fetch_ulip_response(params, type)
    return false if type.nil?
    begin
      request = set_request_for_ulip(type)
      params = params.with_indifferent_access
      request.body = (type == "vahan") ? vahan_json(params) : sarathi_json(params)
      Rails.logger.info("########## ULIP Body : #{request.try(:body)} ")
      response = @http.request(request)
      Rails.logger.info("########## ULIP Response : #{response.try(:body)} ") if response.present?
    rescue
      #puts("########## Unable to load fetch_data_vahan config")
      Rails.logger.info("########## Unable to load fetch_data_vahan config")
    end
    if response.present? &&  response.code.to_i == 200
      Rails.logger.info("HTTP POST request successful")
      Rails.logger.info("Response body: #{response.try(:body)}")
    else
      # puts "HTTP POST request failed with response code #{response.code}"
      Rails.logger.info("Response body: #{response.try(:body)}")
    end
    return response
  end

  private
  def vahan_json(params)
    {
      "vehiclenumber" => params["vehiclenumber"]
    }.to_json
  end

  def sarathi_json(params)
    {
      "dlnumber"=> params[:dlnumber], "dob"=> params[:dob]
    }.to_json
  end

  def set_request_for_ulip(type)
    url = ""
    if type == "vahan"
      url = "https://ulip.settyl.com/api/vahan"
    elsif type == "sarathi"
      url = "https://ulip.settyl.com/api/sarathi"
    end
    url = URI.parse(url)
    #url = URI.parse(UlipIntegration.url(type))
    Rails.logger.info("########## ULIP URl and type: #{url} and #{type}")
    @http = Net::HTTP.new(url.host, url.port)
    @http.use_ssl = true
    @http.verify_mode = OpenSSL::SSL::VERIFY_NONE
    @http.set_debug_output($stdout)
    request = Net::HTTP::Post.new(url.path)
    request['Content-Type'] = 'application/json'
    request['x-api-key'] = UlipIntegration.api_key
    return request
  end
end
