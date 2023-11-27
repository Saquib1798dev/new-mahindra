class SmscountrySmsIntegration
  class << self
    def sms_params(company_id=nil)
      sms_params = defined?(SMS_PARAMS) && SMS_PARAMS.try(:[], :sms_country) || {}
      sms_params[:"#{company_id}"].presence || sms_params
    end

    def request_params(company_id=nil)
      sms_params(company_id)[:request_params]
    end

    def api_url(company_id=nil)
      sms_params(company_id)[:api_url]
    end

    def send_sms(message, mobile_number, sender_id, send_at, company_id=nil, content_id=nil)
      _api_url = api_url(company_id)
      return [nil, "missing configuration"] unless _api_url.present?
  
      message = message.to_s.strip.gsub(/\n/,' ')[0,160]
      params = request_params(company_id).merge('mobilenumber' => mobile_number, 'message' => message)
      params.merge!("sid" => sender_id) if sender_id
  
      url = URI.parse(_api_url)
      request = Net::HTTP::Post.new(url.path)
      request.set_form_data(params)
      response = Net::HTTP.new(url.host, url.port).start { |http| http.request(request) }
  
      # If U are Behind The Proxy Comment Above Line And Uncomment Below Line, Give The Proxy Ip & Port
      #response = Net::HTTP::Proxy("PROXY IP", PROXYPORT).new(url.host, url.port).start {|http| http.request(request) }
  
      message_id = response.body.match(/^OK:(\d*)/).try(:[],1) if ( Net::HTTPSuccess === response)
      return message_id, response.body
    end
  end
end
