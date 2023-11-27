class PinnacleWhatsAppIntegration

    class << self
        def sms_params(company_id=nil)
            @sms_params ||= defined?(SMS_PARAMS) && SMS_PARAMS.try(:[], :pinnacle_whatsapp) || {}
            @sms_params[:"#{company_id}"].presence || sms_params
        end

        def optin_url(company_id=nil)
            sms_params(company_id)[:optin_url]
        end

        def api_url(company_id=nil)
            sms_params(company_id)[:api_url]
        end

        def api_key(company_id=nil)
            sms_params(company_id)[:api_key]
        end

        def dispatch_template_id(company_id=nil)
            sms_params(company_id)[:dispatch_template_id]
        end

        def send_whatsapp_msg(lr,company_id=nil)
            return unless lr.try(:consignee_phone).present?
            _optin_url = optin_url(company_id)
            _api_url   = api_url(company_id)
            _api_key   = api_key(company_id)
            _dispatch_template_id = dispatch_template_id(company_id)

            res1 = HttpSender.new(_optin_url).post_json(optin_json(lr), {apikey: _api_key})
            Rails.logger.info "Pinnacle: Optin response for LR #{lr.number}. code: #{res1.try(:code)} body: #{res1.try(:body)}"
            raise ShipxException.new("Pinnacle: Optin error for LR #{lr.number}. code: #{res1.try(:code)} body: #{res1.try(:body)}", self) if raise_exception_optin?(res1)

            if should_send_sms?(res1)
              send_sms(lr, company_id)
            else
              res2 = HttpSender.new(_api_url).post_json(message_json(lr,_dispatch_template_id), {apikey: _api_key})
              Rails.logger.info "Pinnacle: HSM Message response for LR #{lr.number}. code: #{res2.try(:code)} body: #{res2.try(:body)}"
              raise ShipxException.new("Pinnacle: HSM Message error for LR #{lr.try(:number)}. code: #{res2.try(:code)} body: #{res2.try(:body)}", self) if raise_exception_message?(res2)
            end
        end

        def optin_json(lr)
          {"contact": lr.consignee_phone}.to_json
        end

        def message_json(lr,template_id=nil)
            {
                "to": lr.consignee_phone,
                "type": "hsm",
                "message":{ "templateid": template_id,
                            "placeholders": ["LR #{lr.number}","#{lr.original_eta.try(:strftime, "%d-%m-%Y")}"]
                          },
                "gotomodule":"0"}.to_json
        end

        def raise_exception_optin?(res)
            return true unless ["200","201"].include?(res.try(:code))
            body_code = JSON.parse(res.body)['code'] if res.body.present?
            return true unless ["200", "201", "WA019"].include?(body_code.to_s.strip)
            false
        end

        def raise_exception_message?(res)
            return true unless ["200","201"].include?(res.try(:code))
            body_code = JSON.parse(res.body)['code'] if res.body.present?
            return true unless ["200", "201"].include?(body_code.to_s.strip)
            false
        end

        def should_send_sms?(res)
           body_code = JSON.parse(res.body)['code'] if res.body.present?
           body_status = JSON.parse(res.body)['status'] if res.body.present?
           return true if body_code == 'WA019' && body_status.downcase == "Invalid whatsapp number".downcase
           false
        end

        def send_sms(lr, company_id)
            mobile_number = lr.consignee_phone
            lr_number = lr.number
            eta = lr.original_eta.try(:strftime, "%d-%m-%Y")
            message = "LR #{lr_number} has been dispatched. You are expected to receive the same on #{eta}"
            SMSNotifier.deliver_sms(message, mobile_number, false, nil, company_id)
        end
    end
end