require 'json'
require 'net/http'
require 'uri'

class DealerportalWebhookIntegration
  WEBHOOK_URL = "https://dealerportal.mllqa.com/api/public/indent/updateConsignments"
  AUTH_TOKEN = "edb53ea6bf5d5fef8afd1407edefa17c6079dbd29527bb9e97add985acaf55da"

  def self.send_success(trip)
    # payload = {
    #   trip_number: trip.number,
    #   indent_number: trip.reference_number,
    #   lrs: trip.lrs.map do |lr|
    #     {
    #       lr_number: lr&.number,
    #       consignor_code: lr&.consignor_company&.code,
    #       consignee_code: lr&.consignee_company&.code,
    #       consignor: lr&.consignor_name,
    #       consignee: lr&.consignee_name,
    #       invoice_number: lr&.consignment_invoices&.pluck(:invoice_number),
    #       do_number: lr&.consignment_invoices&.pluck(:delivery_order_number),
    #       product_code: lr&.lr_content&.pluck(:product_name),
    #       product_count: lr&.lr_content&.count
    #     }
    #   end
    # }
    payload = {
      trip_number: trip.number,
      indent_number: trip.reference_number,
        status: 'success',
        lr_details: trip.lrs.map do |lr|
          {
            lr_number: lr.number,
            consignor_code: lr.consignor_company&.code,
            consignee_code: lr.consignee_company&.code,
            invoice_details: lr.consignment_invoices.map do |invoice|
              {
                delivery_order_number: invoice.delivery_order_number,
                invoice_number: invoice.invoice_number,
                product_list: lr.lr_contents
                                .where(consignment_invoice_id: invoice.id)
                                .map do |content|
                  {
                    product_code: content.product_name,
                    product_count: content.package_count
                  }
                end
              }
            end
          }
        end
    }
    Rails.logger.info "send_success payload: #{payload.inspect}"
    send_webhook(payload: payload, type: :success)
  end

  def self.send_failure(failed_lrs, message = "Trip creation failed")
    payload = {
      message: message,
      failed_lr_numbers: failed_lrs|| ["Not persisted"]
    }
    Rails.logger.info "send_failure payload: #{payload.inspect}"
    send_webhook(payload: payload, type: :failure)
  end

  private

  def self.send_webhook(payload:, type:)
    uri = URI.parse(WEBHOOK_URL)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")

    request = Net::HTTP::Post.new(uri.path, {
      'Content-Type' => 'application/json',
      'API-KEY' => AUTH_TOKEN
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


payload = {
  data: {
    indent_id: trip.reference_number,
    status: 'success',
    lr_details: trip.lrs.map do |lr|
      {
        lr_number: lr.number,
        consignor_code: lr.consignor_company&.code,
        consignee_code: lr.consignee_company&.code,
        invoice_details: lr.consignment_invoices.map do |invoice|
          {
            delivery_order_number: invoice.delivery_order_number,
            invoice_number: invoice.invoice_number,
            product_list: lr.lr_contents
                            .where(consignment_invoice_id: invoice.id)
                            .map do |content|
              {
                product_code: content.product_name,
                product_count: content.package_count
              }
            end
          }
        end
      }
    end
  }
}
