class ServiceProviderEInvoiceIntegration
  attr_accessor :invoice

  # def post_e_invoice
  #   begin
  #     return unless invoice.present?
  #     res = self.class::Post.new(invoice).submit
  #     update_e_invoice_status(res)
  #   rescue Exception => e
  #     Rails.logger.error("E-Invoice Post Error id #{invoice.id} number #{invoice.number} >>> " + e.inspect)
  #     Rails.logger.error("backtrace: " + e.backtrace.inspect) if e.respond_to?(:backtrace)
  #     raise ShipxException.new("Unable to Post E-Invoice #{invoice.number} #{e.message}", invoice)
  #   end
  # end

  def post_e_invoice
    begin
      return unless invoice.present?

      # Submit the e-invoice
      res = self.class::Post.new(invoice).submit
      update_e_invoice_status(res)
      Rails.logger.info "----rec submit e-invoice---#{res.inspect}"

      # Update the invoice status based on the response
      event = update_e_invoice_status(res) #on event updation we can check it was sucess or not
      invoice.reload
      # Check if the response indicates success
      if res.status == Invoice::SUBMITTED && (res.number.present? || res.qr_code.present?)
        # event = update_e_invoice_status(res)
        creator = invoice.events.last.creator
        Rails.logger.info "==========POSTEINVOICE========1#{creator.inspect}====="

        # extensions = Extension.where(company_id: [invoice.customer_id,invoice.vendor_id], extension_point_type:"Notifier", extension_point: ["shipper_invoice_submit"], class_name:"MnmObExtension", method_name: "send_invoice_on_submit").where(company_id: 489048)
        # extensions = Extension.where(company_id: [invoice.customer_id,invoice.vendor_id], extension_point_type:"Notifier", extension_point: ["shipper_invoice_submit","service_provider_invoice_submit"], class_name:"MnmObExtension", method_name: "send_invoice_on_submit")
        first_transport_order = invoice&.transport_orders&.first
        manifests = if first_transport_order&.respond_to?(:manifests) && first_transport_order.manifests
            first_transport_order.manifests
          elsif first_transport_order&.respond_to?(:manifest)
            [first_transport_order.manifest].compact
          else
            []
          end
        if (manifests.any? { |manifest| manifest&.truck_category&.name&.casecmp('CONVOY')&.zero? }) && (invoice&.shipper_id.eql?489048) # && (extensions.map(&:service_id).include?(invoice.service&.id))
          # Step 1: Sign the invoice PDF immediately
          sleep 40
          invoice.reload
          Rails.logger.info "========start the sign invooice pdf ======"
          Rails.logger.info "=======start the sign invooice pdf=======#{invoice.inspect}"
          invoice.reload
          sleep 20
          invoice.reload
          if SidekiqWorker.is_worker_active?(SignInvoicePdfWorker)
            Rails.logger.info("ServiceProviderEInvoiceIntegration---post_e_invoice---SignInvoicePdfWorker---")
            SignInvoicePdfWorker.perform_at(3.minutes.from_now, invoice.id, creator.id, creator.try(:company_id))
          else
            Rails.logger.info("ServiceProviderEInvoiceIntegration---post_e_invoice---DelayedJob---")
            invoice.send_later_at(3.minutes.since, :sign_invoice_pdf, creator, creator.try(:company_id))
          end
          Rails.logger.info "######################### TEST : #{invoice.e_invoice_number} #####################"

          # Step 2: Delay the sending of the signed invoice PDF
          if SidekiqWorker.is_worker_active?(InvoicePdfWorker)
            InvoicePdfWorker.perform_in(4.minutes, invoice.id, invoice.class)
          else
            send_later_at(4.minutes.since, :send_invoice_pdf, invoice)
          end
          Rails.logger.info "=================POSTEINVOICE 3#{invoice.inspect}============="
        end
      else
        Rails.logger.error("E-Invoice submission failed for Invoice ID #{invoice.id}: #{res.inspect}")
      end
    rescue Exception => e
      Rails.logger.error("E-Invoice Post Error id #{invoice.id} number #{invoice.number} >>> " + e.inspect)
      Rails.logger.error("backtrace: " + e.backtrace.inspect) if e.respond_to?(:backtrace)
      raise ShipxException.new("Unable to Post E-Invoice #{invoice.number} #{e.message}", invoice)
    end
  end

  def send_invoice_pdf(invoice)
    Rails.logger.info "SIGN INVOICE PDF  ........................................................................."
    file_name = "#{invoice.number}_#{invoice.submitted_at.try(:strftime, "%m%d%Y")}_#{invoice.id}.pdf"
    atc = invoice.attachments.where(document_type: Attachment::DIGITAL_SIGNED_DOCUMENT_TYPE).try(:last)
    return nil if atc.blank?
    document =atc.document
    Rails.logger.info "In send invoice pdf......"
    filename_with_path= document.path
    tmp_file = Tempfile.new("#{invoice.id}.pdf")
    document.copy_to_local_file(document.default_style, tmp_file.path)
    begin
      Net::SFTP.start("103.81.88.56", "mpodd", :password => "India@2022") do |sftp|
        Rails.logger.info("MnmObExtension Rails ENV for #{Rails.env}")
        Rails.logger.info("MnmObExtension filename with path #{filename_with_path}")
        Rails.logger.info("MnmObExtension document data  #{document}")
        if Rails.env == "production"
          sftp.remove("/Home/mpodd/#{file_name}")
          sftp.upload(tmp_file.path,"/Home/mpodd/#{file_name}")
        else
          sftp.remove("/Home/mpodd/logifreight/#{file_name}")
          sftp.upload(tmp_file.path,"/Home/mpodd/logifreight/#{file_name}")
        end
      end
    rescue Net::SFTP::StatusException => e
      puts "SFTP upload failed with error: #{e.message}"
    ensure
      tmp_file.close
      tmp_file.unlink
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
