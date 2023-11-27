class ServiceProviderEInvoiceIntegration
  attr_accessor :invoice

  def post_e_invoice
    begin
      return unless invoice.present?
      res = self.class::Post.new(invoice).submit
      update_e_invoice_status(res)
    rescue Exception => e
      Rails.logger.error("E-Invoice Post Error id #{invoice.id} number #{invoice.number} >>> " + e.inspect)
      Rails.logger.error("backtrace: " + e.backtrace.inspect) if e.respond_to?(:backtrace)
      raise ShipxException.new("Unable to Post E-Invoice #{invoice.number} #{e.message}", invoice)
    end
  end

  def cancel_e_invoice
    begin
      return unless invoice.present?
      res = self.class::Cancel.new(invoice).cancel
      update_e_invoice_status(res)
    rescue Exception => e
      Rails.logger.error("E-Invoice Cancel Error id #{invoice.id} number #{invoice.number} >>> " + e.inspect)
      Rails.logger.error("backtrace: " + e.backtrace.inspect) if e.respond_to?(:backtrace)
      raise ShipxException.new("Unable to cancel E-Invoice #{invoice.number} #{e.message}", invoice)
    end
  end

  def update_e_invoice_status(res)
    if res.status == Invoice::SUBMITTED && (res.number.present? || res.qr_code.present?)
      invoice.update_attributes(e_invoice_status: res.status, e_invoice_number: res.number, e_invoice_code: res.qr_code, e_invoice_cancel_expire_date: res.cancel_expire_date)
    elsif res.status == Invoice::CANCELED
      invoice.update_attributes(e_invoice_status: res.status, e_invoice_number: nil, e_invoice_code: nil, e_invoice_cancel_expire_date: nil)
    elsif res.status.present?
      invoice.update_attributes(e_invoice_status: res.status)
    end
    message = res.message || "E-Invoice status updated to #{res.status.humanize} - IRN: #{res.number.to_s}"
    create_event(message)
  end

  def create_event(message="")
    if !user_mandatory? || user.present?
      invoice.events.create!(:creator_id => user.try(:id),
                            :reported_by => user.try(:name),
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(Invoice, Event::GENERAL).try(:id),
                            :occurred_at => Time.current,
                            :description => message.to_s[0..254]
                          )
    end
  end

  def user_mandatory?
    false
  end

  def user
    nil
  end

  def cancel_allowed?
    true
  end

end

# { :number => Integer,
#   :cancel_expire_date => DateTime ,
#   :qr_code => String,
#   :status => String,
#   :message => String
# }
