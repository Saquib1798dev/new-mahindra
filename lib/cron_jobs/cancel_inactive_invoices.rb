#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "canceling inactive invoices.."
puts "started at #{Time.current}"

company_id = (ARGV[0]).to_i
type   = (ARGV[1])&.downcase
retention_days = (ARGV[2].presence || 7).to_i
puts "company_id #{company_id},invoice type #{type},retention_days #{retention_days}"

return if retention_days < 1
return unless type == "customer" || type == "vendor"

 if type == "customer"
  invoice_ids = Invoice.where(vendor_id: company_id).where("updated_at < ?", retention_days.days.ago).
                where("NOT EXISTS (select '1' from transport_orders where invoice_id = invoices.id)").pluck(:id)
else
  invoice_ids= Invoice.where(customer_id: company_id).where("updated_at < ?", retention_days.days.ago).
                where("NOT EXISTS (select '1' from transport_orders where invoice_id = invoices.id)").pluck(:id)
end

puts "invoice ids are [#{invoice_ids.join(', ')}]"
invoice_ids.each_slice(100) do |_ids|
  invoices = Invoice.where(id: _ids).all
  invoices.each do |invoice|
    next unless invoice.can_cancel_invoice? && invoice&.payments.where('status in (?)',[Payment::STATUS_PAID,Payment::STATUS_TO_PAY,Payment::STATUS_INITIATED]).blank?
      if invoice&.events.blank?
         invoice.destroy
      else
       invoice.cancel!(invoice)
      end
  end
end
puts "finished canceling inactive invoices"
puts "ended at #{Time.current}"
puts "**************************"
