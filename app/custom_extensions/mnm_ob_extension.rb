class MnmObExtension
  def send_invoice_on_submit(event, retry_count=1)
    Rails.logger.info("MNM_OB i = #{event.eventable_id} retry #{retry_count}")
    return if retry_count == 5
    invoice = event.eventable
    if invoice.number.blank?
      return send_later(:send_invoice_on_submit, event, retry_count + 1)
    end
    raise APIError.new(message: "MNM_OB_INVOICE: Invoice is not submitted", status: APIError::RecordInvalid, code: "API00002") if invoice.number.blank?
    creator = event.creator 
    #print_xml, companies = invoice.try(:xml_and_companies_for_invoice_print, creator.try(:company_id), false) 
    #unsigned_pdf = invoice.try(:generate_pdf, print_xml, companies)  
    #attachment = invoice.attachments.build(document_type: Attachment::GENERAL_DOCUMENT_TYPE, document: File.open(unsigned_pdf))
    #invoice.save 
    #File.delete(unsigned_pdf) if unsigned_pdf && File.exist?(unsigned_pdf) 
    invoice.try(:sign_invoice_pdf, creator, creator.try(:company_id))
    send_later(:send_invoice_pdf, invoice)
  end

  def send_invoice_pdf(invoice) 
    file_name = "#{invoice.number}_#{invoice.submitted_at.try(:strftime, "%m%d%Y")}_#{invoice.id}.pdf" 
    atc = invoice.attachments.where(document_type: Attachment::DIGITAL_SIGNED_DOCUMENT_TYPE).try(:last)
    return nil if atc.blank?
    document =atc.document
    filename_with_path= document.path 
    tmp_file = Tempfile.new("#{invoice.id}.pdf") 
    document.copy_to_local_file(document.default_style, tmp_file.path) 
    begin 
      Net::SFTP.start("103.81.88.56", "mpodd", :password => "India@2022") do |sftp| 
        sftp.remove("/Home/mpodd/Logifreight/#{file_name}")
        sftp.upload(tmp_file.path,"/Home/mpodd/Logifreight/#{file_name}")
      end 
    rescue Net::SFTP::StatusException => e 
      puts "SFTP upload failed with error: #{e.message}" 
    ensure
      tmp_file.close
      tmp_file.unlink
    end
  end 
end
