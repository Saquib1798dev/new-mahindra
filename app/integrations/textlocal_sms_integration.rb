class TextlocalSmsIntegration
  class << self
    def sms_params(company_id = nil)
      sms_params = defined?(SMS_PARAMS) && SMS_PARAMS.try(:[], :textlocal_sms)
      sms_params[:"#{company_id}"].presence || sms_params
    end

    def request_params(company_id = nil)
      sms_params(company_id)[:request_params]
    end

    def api_url(company_id = nil)
      sms_params(company_id)[:api_url]
    end

    def send_sms(message, mobile_number, sender_id, send_at, company_id=nil, content_id=nil)
      _api_url = api_url(company_id)
      return [nil, "missing configuration"] unless _api_url.present?
      message = message.to_s.strip.gsub(/\n/,' ')[0,160]
      mobile_number = TranstechHelper.sanitize_mobile_no(mobile_number)
      params = request_params(company_id).merge('message' => message, 'numbers' => mobile_number)
      uri = URI.parse(_api_url)
      response = Net::HTTP.post_form(uri, params)
      message_id = JSON.parse(response.body)["messages"].try(:first).try(:[], "id") if Net::HTTPSuccess === response
      return message_id, response.body
    end
  end
end
