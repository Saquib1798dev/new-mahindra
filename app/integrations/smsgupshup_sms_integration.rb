class SmsgupshupSmsIntegration
  class << self
    def sms_params(company_id=nil)
      sms_params = defined?(SMS_PARAMS) && SMS_PARAMS.try(:[], :sms_gupshup) || {}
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
      return unless _api_url.present?
  
      message = message.to_s.strip.gsub(/\n/,' ')[0,160]
      params = request_params(company_id).merge('send_to' => mobile_number.to_s, 'msg' => message)
      params.merge!({ "timestamp" => send_at }) if send_at
  
      params_str = params.map { |k, v| k.to_s + '=' + URI.escape(v) }.join('&')
      result = HTTPClient.new.get(_api_url + params_str)
  
      message_id = result.content.match('^success \| (\d{12}) \| (\d+)-(\d+)')[3] if result.status == 200 && result.content.match('^success')
  
      return message_id, result.content
    end
  end
end

