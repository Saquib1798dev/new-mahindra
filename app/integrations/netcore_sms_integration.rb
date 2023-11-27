class NetcoreSmsIntegration
  class << self
    def sms_params(company_id=nil)
      sms_params = defined?(SMS_PARAMS) && SMS_PARAMS.try(:[], :netcore) || {}
      sms_params[:"#{company_id}"].presence || sms_params
    end

    def request_params(company_id=nil)
      sms_params(company_id)[:request_params]
    end

    def api_url(company_id=nil)
      sms_params(company_id)[:api_url]
    end

    def send_sms(message, mobile_number, sender_id, send_at, company_id=nil, content_id=nil)
      return unless api_url(company_id).present?
  
      params = request_params(company_id).merge('to' => mobile_number.to_s, 'text' => message)
      params.merge!({ "timestamp" => send_at }) if send_at
  
      params_str = params.map { |k, v| k.to_s + '=' + URI.escape(v) }.join('&')
      result = HTTPClient.new.get(api_url(company_id) + params_str)
  
      message_id = result.content.match('^SUCCESS:.*has been sent.([\d,\s]+)').try(:[], 1) if result.status == 200 && result.content.match('^SUCCESS')
  
      return message_id, result.content
    end
  end
end

