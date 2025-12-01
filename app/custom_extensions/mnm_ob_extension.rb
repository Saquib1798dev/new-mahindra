class MnmObExtension
  def send_invoice_on_submit(event, retry_count=1)
    Rails.logger.info("MNM_OB i = #{event.eventable_id} retry #{retry_count}")
    return if retry_count == 5
    invoice = event.eventable
    if invoice&.number.blank?
      if SidekiqWorker.is_worker_active?(InvoiceSenderWorker)
        Rails.logger.info("after the if statement-InvoiceSenderWorker-xxxx")
        return InvoiceSenderWorker.perform_async(event.id, retry_count + 1)
      else
        Rails.logger.info("after the if statement-delayedsend_invoice_on_submit--xxxx")
        return send_later(:send_invoice_on_submit, event, retry_count + 1)
      end
    end
    raise APIError.new(message: "MNM_OB_INVOICE: Invoice is not submitted", status: APIError::RecordInvalid, code: "API00002") if invoice.number.blank?
    creator = event.creator 
    #print_xml, companies = invoice.try(:xml_and_companies_for_invoice_print, creator.try(:company_id), false) 
    #unsigned_pdf = invoice.try(:generate_pdf, print_xml, companies)  
    #attachment = invoice.attachments.build(document_type: Attachment::GENERAL_DOCUMENT_TYPE, document: File.open(unsigned_pdf))
    #invoice.save 
    #File.delete(unsigned_pdf) if unsigned_pdf && File.exist?(unsigned_pdf)
    Rails.logger.info "======== MnmObExtension =======1=="
    
    # This code is commented out for temprory purpose because this change is partial , there are many more changes related to this but its not in upgrade for now
    # extensions = Extension.where(company_id: [invoice.customer_id,invoice.vendor_id], extension_point_type:"]ier", extension_point: ["shipper_invoice_submit","service_provider_invoice_submit"], class_name:"MnmObExtension", method_name: "send_invoice_on_submit")
    # unless extensions.map(&:service_id).include?(invoice.service&.id)
    first_transport_order = invoice&.transport_orders&.first
    manifests = if first_transport_order&.respond_to?(:manifests) && first_transport_order.manifests
        first_transport_order.manifests
      elsif first_transport_order&.respond_to?(:manifest)
        [first_transport_order.manifest].compact
      else
        []
      end
    unless (manifests.any? { |manifest| manifest&.truck_category&.name&.casecmp('CONVOY')&.zero? }) && [489048, 489339, 489089].include?(invoice&.shipper_id) #old code (invoice&.shipper_id.eql?489048)
      extension = Extension.where(extension_point_type:"Property Extension", extension_point: 'invoice_extended_properties', class_name:"MnmObExtension", method_name: "send_invoice_pdf")
      invoice.try(:sign_invoice_pdf, creator, creator.try(:company_id))
      #sidekiq delayed job change
      Rails.logger.info("before the if statement-InvoicePdfWorker-xxxx")
      #this is the condition
      #add the logic for the #I1763 send the invoice to sftp
      vendor_name = invoice&.vendor&.name
      vendor_id   = invoice&.vendor&.id
      customer_id = invoice&.customer&.id
      excluded_vendors = extension.map { |e| e.company.name }

      should_perform = !excluded_vendors.include?(vendor_name) || (
        vendor_id == 485033 &&
        [489048, 489339, 489089].include?(customer_id) #note QA[ id: 489048, name: "AUTO SECTOR OUTBOUND", id: 489339, name: "FARM EQUIPMENT SECTOR",id: 489089, name: "SWARAJ DIVISION"]
      )
      if SidekiqWorker.is_worker_active?(InvoicePdfWorker)
        Rails.logger.info("after the if statement-InvoicePdfWorker-xxxx")
        # InvoicePdfWorker.perform_async(invoice.id, invoice.class) if !extension.map{|e| e.company.name}.include?(invoice&.vendor&.name) || (invoice&.vendor&.name == "MLL M&M OUTBOUND" && invoice&.customer.name == "AUTO SECTOR OUTBOUND")
        InvoicePdfWorker.perform_in(20.seconds, invoice.id, invoice.class) if should_perform
      else
        Rails.logger.info(" bharteedevi 2 after the else statement-delayed-job-send-invoice-pdf-xxxx")
        # send_later(:send_invoice_pdf, invoice) if !extension.map{|e| e.company.name}.include?(invoice&.vendor&.name) || (invoice&.vendor&.name == "MLL M&M OUTBOUND" && invoice&.customer.name == "AUTO SECTOR OUTBOUND")
        # send_later(:send_invoice_pdf, invoice) if should_perform
        # MnmObExtension.send_later(:send_invoice_pdf, invoice&.id) if should_perform
        MnmObExtension.new.delay.send_invoice_pdf(invoice.id) if should_perform
        Rails.logger.info(" bharteedevi 1 after the else statement-delayed-job-send-invoice-pdf-xxxx")
      end
    end
    Rails.logger.info "======== MnmObExtension ======3==="
  end

  def send_invoice_pdf(invoice_id)
    invoice = Invoice.find(invoice_id)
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
end