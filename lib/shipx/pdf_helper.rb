module PdfHelper

  def self.generate_pdf(template_base_name, print_xml = nil, template_priority_order = [], reference =nil, template_date = Date.current, print_format_name = nil)
    Rails.logger.info("###################################")
    template = TemplateHelper.template(SHIPX_PRINT, template_base_name, template_priority_order, reference, template_date, print_format_name)
    @content = ShipX::Xslt.new(template).apply_to(print_xml).gsub(/src="/, "src=\"file://#{Rails.root.join('public')}/\\1") if template.present? && print_xml.present?
    pdf = WickedPdf.new.pdf_from_string( ApplicationController.new.render_to_string(:template => 'pdf/default', :formats => 'pdf',  :locals => {:@content => @content}) , zoom: 1.15, margin: {right: 0}, orientation: orientation(template), enable_local_file_access: true)
  end

  def self.generate_email_body(email_template_base_name, print_xml=nil, template_priority_order = [] , reference =nil, template_date = Date.current)
    template = TemplateHelper.template(EMAIL, email_template_base_name, template_priority_order, reference, template_date)
    @content = ShipX::Xslt.new(template).apply_to(print_xml) if template.present? && print_xml.present?
  end

  def self.generate_pdf_string(template_base_name, print_xml = nil, template_priority_order = [], reference =nil, template_date = Date.current, content = '')
    Rails.logger.info "Logger 1 >>> PdfHelper module >>> generate_pdf_string template_base_name: #{template_base_name.inspect} SHIPX_PRINT: #{SHIPX_PRINT.inspect} template_priority_order: #{template_priority_order} reference: #{reference.inspect}"
    template = TemplateHelper.template(SHIPX_PRINT, template_base_name, template_priority_order, reference, template_date)
    Rails.logger.info "Logger 2 >>> PdfHelper module >>> generate_pdf_string template: #{template.inspect}"
    @content = content.to_s + ShipX::Xslt.new(template).apply_to(print_xml).gsub(/src="/, "src=\"file://#{Rails.root.join('public')}/\\1") if template.present? && print_xml.present?
    Rails.logger.info "Logger 3 >>> PdfHelper module >>> generate_pdf_string content: #{@content.inspect}, print_xml: #{print_xml.present?}"
    @content
  end

  # old code comment for fesob bulk invoice email issue
  def self.prepare_pdf1(content='', template=nil)
    @content = content
    pdf = WickedPdf.new.pdf_from_string( ApplicationController.new.render_to_string(:template => 'pdf/default', :formats => 'pdf',  :locals => {:@content => @content}) , zoom: 1.15, margin: {right: 0}, orientation: orientation(template), enable_local_file_access: true)
    Rails.logger.info "Logger 1 >>> PdfHelper module >>> prepare_pdf content: #{@content.inspect} template: #{template} pdf: #{pdf.inspect}"
    pdf
  end

  # new code for fesob bulk invoice email issue
  def self.prepare_pdf(content = '', template = nil)
    @content = content
    pdf = WickedPdf.new.pdf_from_string(
      ApplicationController.new.render_to_string(
        template: 'pdf/default',
        formats: ['pdf'],
        layout: false,
        locals: {:@content => @content}
      ),
      zoom: 1.15,
      margin: { right: 0 },
      orientation: orientation(template),
      enable_local_file_access: true
    )

    Rails.logger.info(">>>> Logeer 2 email_bulk_invoices >>>> self.prepare_pdf #{pdf[0..30].inspect}")

    pdf.force_encoding("ASCII-8BIT") if pdf.respond_to?(:force_encoding)

    pdf  # ✅ ensure it's returned
  end


  def self.orientation(template)
    template.to_s.downcase.include?('landscape') ? 'Landscape' : 'Portrait'
  end
end
