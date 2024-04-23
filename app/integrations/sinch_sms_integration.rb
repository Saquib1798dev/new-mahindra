class SinchSmsIntegration

    class << self
        def sms_params
            sms_params = defined?(SMS_PARAMS) && SMS_PARAMS.try(:[], :sinch) || {}
        end

        def request_params
            sms_params[:request_params]
        end

        def api_url
            sms_params[:api_url]
        end

        def send_sms(message, mobile_number, sender_id, send_at, company_id=nil, content_id=nil)
            return # temp stopped this service
            request = set_sinch_sms_request
            request.body = sms_json(message, mobile_number)
            Rails.logger.info("### Sinch SMS Api :: Body => #{request.body}") if request.body.present?
            response = @http.request(request)
            Rails.logger.info("### Sinch SMS Api :: Response Body => #{response.try(:body)}") if response.present?
            respid = JSON.parse(response.body)["respid"] if Net::HTTPSuccess === response
            return respid, response.try(:body)
        end

        def set_sinch_sms_request
            url = URI.parse(api_url)
            @http = Net::HTTP.new(url.host, url.port)
            @http.use_ssl = true
            @http.verify_mode = OpenSSL::SSL::VERIFY_NONE
            request = Net::HTTP::Post.new(url.path)
            request['Content-Type'] = 'application/json'
            request
        end

        def sms_json(message, mobile_number)
            {
                "appid": request_params[:appid],
                "userId": request_params[:login],
                "pass": request_params[:pass],
                "contenttype":"1",
                "selfid":"true",
                "alert":"1",
                "messages":[{"id":"1","msg": message,"to": mobile_number,"from":"MLLCOM"}]
            }.to_json
        end
    end
end
