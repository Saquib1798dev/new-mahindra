class QuoteMailer < ActionMailer::Base
  default :from => ShipxConfig::DEFAULT_EMAIL_SENDER_ID 
  def summary(quote, email)
    @quote = quote
    mail(:to => email, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} Quote summary ref# #{quote.id}")
  end

  def summary_to_shipper(quote, emails, user=nil)
    @quote = quote
    @user = user
    mail(:to => emails, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} Response to your Quote ref# #{quote.id}")
  end

  def summary_to_ops(quote, email)
    @quote = quote
    mail(:to => email, :from => TranstechHelper.email_sender_id(quote), :subject => "New quote: ##{quote.id}-#{quote.service_type}")
  end

  def quote_summary_to_service_provider(quote, emails, cc_emails, link, user=nil)
    @quote = quote
    @user = user
    @link = link
    mail(:to => emails, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} Request for Quote ref# #{quote.id}", :cc => cc_emails)
  end

  def road_ftl_quote_summary_to_service_provider(quote, emails, cc_emails, link, user=nil)
    @quote = quote
    @user = user
    @link = link
    mail(:to => emails, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} Request for Quote ref# #{quote.id}: Full Truck Load", :cc => cc_emails)
  end

  def road_ltl_quote_summary_to_service_provider(quote, emails, cc_emails, link, user=nil)
    @quote = quote
    @user = user
    @link = link
    mail(:to => emails, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} Request for Quote ref# #{quote.id}: Road", :cc => cc_emails)
  end

  def response_send_mail(response, emails, cc_emails, link, user=nil, base_url)
    @quote = response.quote
    @user = user
    @link = link
    service_message = @quote.is_partial_load? ? "Road" :  "Full Truck Load"
    @content = email_content("service_provider_response", response, base_url, @user)
    tc_name = @quote.try(:truck_category).try(:name) || ""
    mail(:to => emails, :from => TranstechHelper.email_sender_id(response), :subject => "#{TranstechHelper.email_prefix(response)} Quote #{@quote.id}: #{tc_name} ", :cc => cc_emails, content_type: 'text/html', template_path: 'common_partials', template_name: 'xslt')
  end

  def shipment_tracking_email(quote, lr, emails, user=nil)
    @quote = quote
    @user = user
    @lr = lr
    mail(:to => emails, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} Tracking information for Booking ref# #{quote.id}")
  end

  def creation_notification_to_shipper(quote, emails)
    @quote = quote
    mail(:to => emails, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} New request: ref# #{quote.id}")
  end

  def booking_notification_to_service_provider(quote, response, emails)
    @quote = quote
    @response = response
    mail(:to => emails, :from => TranstechHelper.email_sender_id(quote), :subject => "#{TranstechHelper.email_prefix(quote)} Booking confirmation ref# #{quote.id}")
  end

  def reminder_to_service_provider(rfp_header, send_to_preference, custom_message)
    emails_list = rfp_header.service_provider_emails(send_to_preference)
    template = TemplateHelper.template(EMAIL, "service_provider_rfp_reminder")
    @email_content = ShipX::Xslt.new(template).
      apply_to(rfp_header.email_xml(custom_message)) if template.present?
    mail(content_type: TranstechHelper.is_html?(@email_content) ? 'text/html' : 'text/plain',
         subject: "#{TranstechHelper.email_prefix(quote)} Reminder for RFP #{rfp_header.reference}",
         to: emails_list, from: TranstechHelper.email_sender_id(rfp_header)) if @email_content.present?
  end

  def email_content(template_base_name,response=nil, base_url, user)
    company_ids = [response.try(:service_provider_id).presence || 1]
    template = TemplateHelper.template(EMAIL, template_base_name, company_ids)
    ShipX::Xslt.new(template).apply_to(response.email_xml(base_url, user)) if template.present? && response.present?
  end
end
