require 'json'
require 'net/http'
require 'uri'

class DealerportalWebhookIntegration
  WEBHOOK_URL = "https://dealerportal.mllqa.com/api/public/indent/updateConsignments"
  AUTH_TOKEN = "edb53ea6bf5d5fef8afd1407edefa17c6079dbd29527bb9e97add985acaf55da"

  def self.dealerportal_webhook_params
    begin
      _params = YAML.load_file('app/custom_extensions/dealerportal_webhook_params.yml')
    rescue
      Rails.logger.info("########## Unable to load DealerPortal integration (DealerPortal-PARAMS) config")
      _params = Hash.new
    end
    dealer_params = _params[:dealerportal_app]
    dealer_params
  end

  def self.api_key
    api_key ||= dealerportal_webhook_params[:auth_token]
    Rails.logger.info("DealerApp: No Authentication token present.") unless api_key.present?
    api_key
  end

  def self.api_url
    url ||= dealerportal_webhook_params[:url]
    Rails.logger.info("DealerApp: No Url specified.") unless url.present?
    url
  end


  def self.send_success(trip)
    payload = {
      trip_number: trip&.number,
      indent_number: trip&.reference_number,
      status: "success",
      lr_details: trip&.lrs.map do |lr|
        {
          lr_number: lr&.number,
          consignor_code: lr&.consignor_company&.code,
          consignee_code: lr&.consignee_company&.code,
          invoice_details: if lr.consignment_invoices.present?
            lr.consignment_invoices.map do |invoice|
              {
                delivery_order_number: invoice&.delivery_order_number || "",
                invoice_number: invoice&.invoice_number || "",
                product_list: lr.lr_contents.map do |content|
                  {
                    product_code: content&.product&.name,
                    product_count: content&.units
                  }
                end
              }
            end
          else
            [
              {
                delivery_order_number: "",
                invoice_number: "",
                product_list: lr.lr_contents.map do |content|
                  {
                    product_code: content&.product&.name,
                    product_count: content&.units
                  }
                end
              }
            ]
          end
        }
      end
    }

    # payload = {
    #   trip_number: trip&.number,
    #   indent_number: trip&.reference_number,
    #   status: "success",
    #   lr_details: trip&.lrs.map do |lr|
    #     {
    #       lr_number: lr&.number,
    #       consignor_code: lr&.consignor_company&.code,
    #       consignee_code: lr&.consignee_company&.code,
    #       invoice_details: lr&.consignment_invoices.map do |invoice|
    #         invoice_hash = {
    #           delivery_order_number: invoice&.delivery_order_number || "",
    #           invoice_number: invoice&.invoice_number || ""
    #         }

    #         # Only add product_list if lr_contents present for this LR
    #         if lr.lr_contents.present?
    #           invoice_hash[:product_list] = lr&.lr_contents.map do |content|
    #             {
    #               product_code: content&.product&.name,
    #               product_count: content&.units
    #             }
    #           end
    #         end

    #         invoice_hash
    #       end
    #     }
    #   end
    # }
    

    Rails.logger.info "send_success payload: #{payload.inspect}"
    send_webhook(payload: payload, type: :success)
  end

  def self.send_failure(failed_lrs, trip, message = "Trip creation failed")
    payload = {
      status: 'failure',
      trip_number: trip&.number,
      indent_number: trip&.reference_number,
      message: message,
      failed_lrs: failed_lrs|| ["Not persisted"]
    }
    Rails.logger.info "send_failure payload: #{payload.inspect}"
    send_webhook(payload: payload, type: :failure)
  end

  private

  def self.send_webhook(payload:, type:)
    uri = URI.parse(api_url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")

    request = Net::HTTP::Post.new(uri.path, {
      'Content-Type' => 'application/json',
      'API-KEY' => api_key
    })
    request.body = payload.to_json

    Rails.logger.info "[DealerPortal][#{type.to_s.upcase}] Payload: #{payload.inspect}"
    response = http.request(request)
    Rails.logger.info "[DealerPortal][#{type.to_s.upcase}] Response: #{response.code} - #{response.body}"
    response
  rescue => e
    Rails.logger.error "[DealerPortal][#{type.to_s.upcase}] Error: #{e.message}"
    nil
  end
end