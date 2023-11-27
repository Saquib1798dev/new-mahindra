class InfobipSmsIntegration
  class << self
    def sms_params(company_id=nil)
      sms_params = defined?(SMS_PARAMS) && SMS_PARAMS.try(:[], :infobip_sms) || {}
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
      mobile_number = TranstechHelper.sanitize_mobile_no(mobile_number)
      params = request_params(company_id).merge('to' => mobile_number, 'text' => message, 'indiaDltContentTemplateId' => content_id.to_s)
      uri = URI(_api_url)
      uri.query = URI.encode_www_form(params)
      response = Net::HTTP.get_response(uri)
      message_id = JSON.parse(response.body)["messages"].try(:first).try(:[], "messageId") if Net::HTTPSuccess === response
      return message_id, response.body
    end
  end
end
