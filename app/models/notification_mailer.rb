class NotificationMailer < ActionMailer::Base
  default :from => ShipxConfig::DEFAULT_EMAIL_SENDER_ID
  def welcome_shipper(user)
    @shipper_user = user
    mail(:to => user.email, :from => TranstechHelper.email_sender_id(user), :subject => 'Welcome to shipX.in') if user.email.present?
  end

  def sangti_error_mailer(users, response_body, trip_id)
    @response = response_body
    @trip_id = trip_id
    mail(:to => users, :from => "mllintgr@emailmahindralogistics.com" , :subject => "#{Rails.env} Mahindra Logifreight Sangti sync faliure for LR: #{@trip_id}") if users.present?
  end

  def statistics_dj_attachments_email(user, email_body)
    mail(
      :to => user, 
      :from => "mllintgr@emailmahindralogistics.com",
      :subject => "Mahindra Logifreight DJ data for statistics: #{Time.now.strftime('file_%Y%m%d_%H%M')} - Server #{Socket.gethostname}",
      :body =>  "#{email_body}"
      ) if user.present?
  end

  def ils_attachments_email(user, res)
    @response = res
    mail(:to => user, :from => "mllintgr@emailmahindralogistics.com", :subject => "Mahindra Logifreight ILS sync failure: #{Date.today.strftime('%Y-%m-%d')}"
      )
  end

  def ils_freightinward_email(user, res)
    @response = res
    mail(:to => user, :from => "mllintgr@emailmahindralogistics.com", :subject => "#{Rails.env}  Mahindra Logifreight IlsFreightinwardIntegration sync failure: #{Date.today.strftime('%Y-%m-%d')}"
      )
  end

  def welcome_shipper_with_password(user, generated_password)
    @shipper_user = user
    @generated_password = generated_password
    mail(:to => user.email, :from => TranstechHelper.email_sender_id(user), :subject => 'Welcome to shipX.in') if user.email.present?
  end

  def shipper_activated(user, generated_password, env_key)
    @shipper_user = user
    @generated_password = generated_password
    @env_key = env_key
    mail(:from => TranstechHelper.email_sender_id(user), :to => user.email, :subject => "Your account with shipX has been activated", :template_path => user.notification_mailer_template_path) if user.email.present?
  end

  def password_reset(user, subject, email_content)
    @email_content = email_content
    mail(:from => TranstechHelper.email_sender_id(user), :to => user.email, :subject => subject) if user.email.present?
  end

  def quote_summary_email(email_ids, subject, email_content, quote)
    @content = email_content
    content_type = TranstechHelper.is_html?(@content) ? 'text/html' : 'text/plain'
    mail(:from => TranstechHelper.email_sender_id(quote), :to => email_ids, :subject => subject, content_type: content_type,
           template_path: 'common_partials',
           template_name: 'xslt') if email_ids.present?
  end

  def welcome_service_provider(user)
    @service_provider_user = user
    mail(:to => user.email, :from => TranstechHelper.email_sender_id(user), :subject => 'Welcome to shipX.in') if user.email.present?
  end

  def service_provider_activated(user, generated_password, env_key)
    @service_provider_user = user
    @generated_password = generated_password
    @env_key = env_key
    mail(:to => user.email, :from => TranstechHelper.email_sender_id(user), :subject => 'Your account with shipX has been activated') if user.email.present?
  end

  def sms_failed(message, phone_number, error)
    @message = message
    @phone_number = phone_number
    @error = error
    mail(:to => Rails.application.config.shipx_exception_recipients, :subject => "SMS failed/delayed: #{Rails.env} #{message}")
  end

  def report(saved_report, user_id=nil)
    user = saved_report.creator.presence || User.find_by_id(saved_report.send_to.first).presence
    email_ids = User.where(id: saved_report.send_to).where(is_disabled: [nil, false]).select('email').map(&:email).compact
    email_ids = (email_ids + saved_report.additional_emails).uniq.select(&:present?)
    return if email_ids.blank?

    report_name = saved_report.name
    #file_name = report_name.underscorize + '.xls'
    #file_name = report_name.underscorize + '.csv'
    report = saved_report.execute(user)

    options = report.respond_to?(:generate_header) ? { columns: report.generate_header.keys,
      headers: report.generate_header.keys.map(&:to_s).map(&:titleize),
      header_format: {weight: "bold"} } : { }
    #attachments[file_name] = report.record_array.to_xls(options)

    record_array = ReportRecord.to_csv(report.record_array)
    header_size = record_array.match(/^[^\n]*\n/).try(:[], 0).try(:size).to_i
    report_in_kb = record_array.bytesize / 1024
    if header_size < 990 && report_in_kb <= Rails.application.config.shipx_report_zip_threshold_kb
      file_name = report_name.underscorize + '.csv'
      attachments[file_name] = record_array 
    elsif report_in_kb <= Rails.application.config.shipx_report_link_threshold_kb
      file_name = report_name.underscorize + '.zip'
      attachments[file_name] = ReportRecord.zip_report(report_name.underscorize, CSV_FORMAT, record_array)
    else
      file_name = report_name + '.zip'
      @expire_time = (Time.now + 1.day).end_of_day.try(:strftime, "%F %T")
      zip_path, zip_name = create_report_file(file_name)
      zip_file = File.open(zip_path, 'wb')
      zip_file.write ReportRecord.zip_report(report_name.underscorize, CSV_FORMAT, record_array)
      zip_file.close()
      @url = URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, download_report_zip_url(file_name: zip_name)).to_s
    end

    mail(to: TranstechHelper.email_sender_id(user), from: TranstechHelper.email_sender_id(user), bcc: email_ids, subject: report_name)
  end

  def mail_report_for_user(user, name, attributes, emails=nil)
    emails = emails.try(:split, ',').try(:flatten).presence || user.try(:email).presence
    if name.present? && attributes.present? && emails.present?
      report = name.camelize.constantize.new(attributes, user)
      @criterias = report.criterias_header if report.respond_to?(:criterias_header)
      record_array = ReportRecord.to_csv(report.record_array, @criterias)
      header_size = record_array.match(/^[^\n]*\n/).try(:[], 0).try(:size).to_i
      return if attributes[:send_blank_report] == 'false' && record_array.try(:size) == 0
      report_in_kb = record_array.bytesize / 1024
      name = name == "secondary_customer_report" ? "customer_report" : name 
      name.insert(0, "#{user.company.code.to_s}_") if user.company.try(:code).present?
      file_name = name.try(:underscorize) + '_' + report.try(:start_date).try(:to_date).to_s + '_' + report.try(:end_date).try(:to_date).to_s
      if header_size < 990 && report_in_kb <= Rails.application.config.shipx_report_zip_threshold_kb
        file_name = file_name + '.csv'
        attachments[file_name] = record_array 
      elsif report_in_kb <= Rails.application.config.shipx_report_link_threshold_kb
        file_name = file_name + '.zip'
        attachments[file_name] = ReportRecord.zip_report(file_name.underscorize, CSV_FORMAT, record_array)
      else
        report_name = file_name
        file_name = file_name + '.zip'
        @expire_time = (Time.now + 1.day).end_of_day.try(:strftime, "%F %T")
        zip_path, zip_name = create_report_file(file_name)
        zip_file = File.open(zip_path, 'wb')
        zip_file.write ReportRecord.zip_report(report_name.underscorize, CSV_FORMAT, record_array)
        zip_file.close()
        # @url = URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, download_report_zip_path(file_name: zip_name)).to_s
        @url = URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS,Rails.application.routes.url_helpers.download_report_zip_path(file_name: zip_name)).to_s
      end
    # mail(to: user.email, subject: name.titleize)

      mail(to: emails, from: TranstechHelper.email_sender_id(user), subject: name.titleize)
    end
  end

  def create_report_file(file_name)
    basename = File.basename(file_name)
    outdir = Rails.root.to_s + '/public/report_attachments/'
    ext = File.extname(basename).presence
    stime = Time.now.strftime("%d%m%Y%H%M%S%L")
    report_file_name = (ext ? stime.to_s + "_" + basename.split(".")[0..-2].join('.') : stime.to_s + "_" + basename) + ext.to_s
    path = outdir + report_file_name
    return path, report_file_name
  end

  def self.get_report_file(file_name)
    outdir = Rails.root.to_s + '/public/report_attachments/'
    path = outdir + file_name.to_s
    return path, file_name
  end

  def mail_with_attachments(attachable, emails, subject, email_content="", _attachments=nil)
    return if emails.blank?
    
    if _attachments.present?
      _attachments.each do  |key, attachment| 
        attachments[key] = attachment
      end
    end
    email_content = email_content.present? ? email_content : "Hi, \nPlease find attached" 
    mail.part :content_type => "multipart/alternative" do |alt|
      alt.part :content_type => "text/html" do |h|
        h.body  email_content
        email_content = ""
      end
    end
    
    mail(to:emails, from:TranstechHelper.email_sender_id(attachable), subject: subject)
  end

  def mail_with_link_in_body(attachable, emails, subject, email_content="", uri)
   return if emails.blank?
   if email_content.present?
    @email_content = email_content
    @url = nil
  else
    @email_content = "Hi, \nClick on the link below to view your requested file \n"
    @url = uri
   end   
   mail(to:emails, from:TranstechHelper.email_sender_id(attachable), subject: subject)
  end

  def read_url_and_zip_or_generate_download_link(report_name, url)
    _attachments  = Hash.new
    record_array = String.new

    record_array = open(url){|f| f.read}

    if record_array.size.to_f/1024.0 <= Rails.application.config.shipx_report_zip_threshold_kb
      file_name = report_name.underscorize
      _attachments["#{file_name}.zip"] = ReportRecord.zip_report(file_name, CSV_FORMAT, record_array)
      _url = nil
    else
      zip_path, zip_name = create_report_file(report_name)
      zip_file           = File.open(zip_path, 'wb')
      zip_file.write ReportRecord.zip_report(report_name, CSV_FORMAT, record_array)
      zip_file.close()

      _url = URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, download_report_zip_path(file_name: zip_name)).to_s
    end
    return [_attachments, _url]
  end

  def send_advanced_report(report)
    if report.all_recepients.flatten.compact.present?
      report_url , response_from_server =  report.get_executable_data
      error_msg = "Error: " + response_from_server.body if response_from_server.code.to_i == 400

      if response_from_server.code.to_i == 200
        attachment_hash, download_link = read_url_and_zip_or_generate_download_link(report_name=report.name, url=report_url)

        if download_link.present?
          content ="Please click on the link to download the Report. (Link will Expire at: #{(Time.now + 1.day).end_of_day.try(:strftime, '%F %T')}) #{download_link}"
        elsif attachment_hash.present?
          content="Hi, PFA Advanced Report: #{report.name} (Periodicity: #{report.periodicity})"
        end

        mail_with_attachments(
          report.creator&.company,
          report.all_recepients,
          report.name,
          content,
          attachment_hash
        )
        report.create_general_event({occurred_at: Time.now, description: 'Report sent successfully'})
      else
        report.create_general_event({occurred_at: Time.now, description: "Report Execution failed. #{error_msg.presence}" })
      end
    else
      report.create_general_event({:description => 'Sending report failed: No Recepients configured', :occurred_at => Time.now})
    end
  end

  def send_otp_email(user, otp)
    @user = user
    @otp = otp
    given_time = Time.parse(user&.generated_at.to_s)
    expiry_time = given_time + (15 * 60) # 15 minutes in seconds
    @expiry_date = expiry_time.strftime("%a, %d %b %Y")
    @expiry_time = expiry_time.strftime("%H:%M:%S")
    Rails.logger.info("otp expiry_time: #{@expiry_time} and expiry_date: #{@expiry_date}")
    apply_custom_mailer_settings if action_name == 'send_otp_email'
    mail(to: @user.email, :from => "otp-logifreight@emailmahindralogistics.com", subject: "[LogiFreight] - Login Verification OTP")
  end

  def send_email_to_ba(procurement_request, service_provider, ba_email, ba_name)
    @procurement_request = procurement_request
    @service_provider = service_provider
    @ba_email = ba_email
    @ba_name = ba_name
    mail(:to => @ba_email, :from => "mllintgr@emailmahindralogistics.com" , :subject => "Mahindra Logistics Limited - Details of your Pickup") if @ba_email.present?
  end

  def pickup_details_for_user(user, challan, trip, pickup_eta = false)
    @user = user
    @challan = challan
    @trip = trip
    # mail(:to => @trip&.lrs&.first&.consignor_email, :from => TranstechHelper.email_sender_id(@user), :subject => 'Mahindra Logistics Limited - Details of your Pickup') if @trip&.lrs&.first&.consignor_email.present?
    @pickup_eta = pickup_eta
    if pickup_eta.eql?(true)
      consignor_emails = @trip.lrs.pluck(:consignor_email)# Get emails
      consignor_emails.each do |email|
       next unless email.present?

       # Find the corresponding lr object for the email
       @lr = @trip.lrs.find { |lr| lr.consignor_email == email }
       next unless lr

       mail(to: email, from: TranstechHelper.email_sender_id(@user), subject: 'Mahindra Logistics Limited - Details of your Pickup').deliver
      end
    elsif @trip&.lrs&.count > 1
      # binding.pry
      # Rails.logger.info "=============pickup_detail_for_user==========#{@trip.lrs.count}"
      # consignor_emails = @trip.lrs.pluck(:consignor_email)# Get emails
      # consignor_emails.each do |email|
      #   next unless email.present?

      #   # Find the corresponding lr object for the email
      #   @lr = @trip.lrs.find { |lr| lr.consignor_email == email }
      #   next unless @lr

      #   mail(to: email, from: TranstechHelper.email_sender_id(@user), subject: 'Mahindra Logistics Limited - Details of your Pickup').deliver
      # end

      Rails.logger.info "=============pickup_detail_for_user==========#{@trip.lrs.count}"
      @trip.lrs.each_with_index do |lr, index|
        next unless lr.consignor_email.present?

        Rails.logger.info "==> Processing LR ##{index + 1}: LR Number: #{lr&.number}, Email: #{lr&.consignor_email}"

        @lr = lr # assign current lr
        mail = mail(
          to: lr&.consignor_email,
          from: TranstechHelper.email_sender_id(@user),
          subject: 'Mahindra Logistics Limited - Details of your Pickup'
        )

        # Modify the headers to make it unique if same
        mail.header["Message-ID"] = "<#{SecureRandom.uuid}@example.com>"

        # Deliver the email
        mail.deliver!

        Rails.logger.info "==> Email sent to #{lr&.consignor_email} for LR Number: #{lr&.number}"
      end
    elsif @trip&.lrs&.count == 1
      @lr = @trip.lrs.first
      mail(:to => @trip&.lrs&.first&.consignor_email, :from => TranstechHelper.email_sender_id(@user), :subject => 'Mahindra Logistics Limited - Details of your Pickup') if @trip&.lrs&.first&.consignor_email.present?
    end
  end

  private
  # this two method set the custom yml for the send otp email.
  def apply_custom_mailer_settings
    custom_mailer_settings = load_custom_mailer_settings

    if custom_mailer_settings.present?
      self.smtp_settings = custom_mailer_settings
      self.delivery_method = :smtp
    end
  end

  def load_custom_mailer_settings
    custom_mailer_file_path = Rails.root.join('config', 'custom_mailer.yml')
    YAML.load_file(custom_mailer_file_path) if File.exist?(custom_mailer_file_path)
  end

end
