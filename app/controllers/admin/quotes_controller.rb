class Admin::QuotesController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_quotes, :except => [:bookings, :close_popup]
  before_action :set_menu_to_bookings, :only => [:bookings]

=begin
  Quote.content_columns.each do |column|
      in_place_edit_for :quote, column.name
  end
=end

  def index
    @quotes = submitted_quotes.paginate :page => params[:page], :per_page => 20

    respond_to do |format|
      format.html # index.html.erb
    end
  end

  def bookings
    @quotes = booked_quotes.paginate :page => params[:page], :per_page => 20

    respond_to do |format|
      format.html # bookings.html.erb
    end
  end

  # GET /quotes/1/edit
  def edit
    @quote = Quote.find(params[:id])
  end

  # PUT /quotes/1
  def update
    @quote = Quote.find(params[:id])

    if @quote.update_attributes(params[:quote])
      flash[:notice] = "Quote was successfully updated."
      redirect_to admin_quote_responses_path(@quote)
    else
      render :action => "edit"
    end
  end

  def show
    @quote = Quote.find(params[:id])

    respond_to do |format|
      format.html # show.html.erb
    end
  end

  # GET /quotes/1/by_email
  def by_email
    @quote = Quote.find(params[:id])
    @emails = @quote.shipper_contact_emails
  end

  # POST /quotes/1/send_email
  def send_email
    @quote = Quote.find(params[:id])
    @user = nil
    if params[:emails].present?
      first_email,rest = params[:emails].split(',',2)
      @user = User.find_by_email(first_email)
    end

    if SidekiqWorker.is_worker_active?(ShipperQuoteSummaryWorker)
      Rails.logger.info("QuotesController---send_email---ShipperQuoteSummaryWorker---")
      ShipperQuoteSummaryWorker.perform_async(@quote.id, params[:emails], @user.id)
    else
      Rails.logger.info("QuotesController---send_email---DelayedJob---")
      QuoteMailer.delay.summary_to_shipper(@quote, params[:emails], @user)
    end
    @quote.update_attribute(:new_response_entered_flag, false) if @quote.new_response_entered_flag == true
    flash[:success] = "Email sent to #{params[:emails]}"
    redirect_to admin_quote_responses_path(@quote)
  end

  # GET /quotes/1/sp_email_form?sp_response_id=2
  def sp_email_form
    @quote = Quote.find(params[:id])
    @response = QuoteServiceProviderResponse.find(params[:sp_response_id])
    @service_provider = @response.service_provider
    @users = @response.find_contact_users

    # TODO Remove OLD Code
=begin
    @service_provider = @response.service_provider
    @emails = @service_provider.find_contact_emails(@quote.origin, @quote.destination)
    @users  = @service_provider.facilities.sort_by { |f| f.city}.collect { |f| f.users}.flatten
=end
  end

  # TODO Refactor this action.
  # POST /quotes/1/send_email_to_sp
  def send_email_to_sp
    @quote = Quote.find(params[:id])

    recipients, cc_emails = "", ""

    if params[:user].present? && params[:user][:to].present?
      recipients = give_emails(params[:user][:to])
    end

    if params[:user].present? && params[:user][:cc].present?
      cc_emails  = give_emails(params[:user][:cc])
    end

    if params[:additional_to_email].present?
      if recipients.present?
        recipients = recipients + ", " + params[:additional_to_email]
      else
        recipients = params[:additional_to_email]
      end
    end

    if params[:additional_cc_email].present?
      if cc_emails.present?
        cc_emails = cc_emails + ", " + params[:additional_cc_email]
      else
        cc_emails = params[:additional_cc_email]
      end
    end

    # Hack, service providers don't like automated emails :-)
    # but send's name of the first user only, so careful
    if recipients.present?
      first_email,rest = recipients.split(', ',2)
      @user = User.find_by_email(first_email)
    end

    if @quote.is_ftl?
      if SidekiqWorker.is_worker_active?(RoadFtlQuoteSummaryWorker)
        Rails.logger.info("QuotesController---send_email_to_sp---RoadFtlQuoteSummaryWorker---")
        RoadFtlQuoteSummaryWorker.perform_async(@quote.id, recipients, cc_emails, params[:link], @user.id)
      else
        Rails.logger.info("QuotesController---send_email_to_sp---DelayedJob---")
        QuoteMailer.delay.road_ftl_quote_summary_to_service_provider(@quote, recipients, cc_emails, params[:link], @user)
      end
    elsif @quote.is_ltl?
      if SidekiqWorker.is_worker_active?(RoadLtlQuoteSummaryWorker)
        Rails.logger.info("QuotesController---send_email_to_sp---RoadLtlQuoteSummaryWorker---")
        RoadLtlQuoteSummaryWorker.perform_async(@quote.id, recipients, cc_emails, params[:link], @user.id)
      else
        Rails.logger.info("QuotesController---send_email_to_sp---DelayedJob---")
        QuoteMailer.delay.road_ltl_quote_summary_to_service_provider(@quote, recipients, cc_emails, params[:link], @user)
      end
    end
    flash[:success] = "Email sent to service provider (#{recipients}  #{cc_emails})."
    redirect_to admin_quote_responses_path(@quote)
  end

  # GET /quotes/1/sp_sms_form?sp_response_id=2
  def sp_sms_form
    @quote = Quote.find(params[:id])
    @response = QuoteServiceProviderResponse.find(params[:sp_response_id])
    @service_provider = @response.service_provider
    @users = @response.find_contact_users

    # TODO Old code, to be removed
=begin
    @service_provider = @response.service_provider
    @users  = @service_provider.facilities.sort_by { |f| f.city}.collect { |f| f.users}.flatten
=end
  end

  # POST /quotes/1/send_sms_to_sp
  def send_sms_to_sp
    @quote = Quote.find(params[:id])
    show_shipper_name = params[:show_shipper_name]
    show_shipper_name = (show_shipper_name == 'true' ? true : false)
    content_id = nil
    if params[:message].present? 
      message = params[:message] 
    else
      message, content_id = @quote.to_sms(show_shipper_name, true, with_content_id=true)
      message = message[0,160]
    end
    params_hash = (params[:user].present? && params[:user][:to].present? ? params[:user][:to] : nil)
    mobile_numbers = give_mobile_numbers(params_hash, params[:additional_mobile_numbers], params[:country_code])
    mobile_numbers.each do |mobile_number|
      user = User.shipx_admin
      if SidekiqWorker.is_worker_active?(UserSendSmsWorker)
        Rails.logger.info("QuotesController---send_sms_to_sp---SendSmsWorker---")
        UserSendSmsWorker.perform_async(user.id, message, mobile_number, false, nil, nil, content_id)
      else
        Rails.logger.info("QuotesController---send_sms_to_sp---DelayedJob---")
        user.send_later(:send_sms, message, mobile_number, false, nil, nil, content_id)
      end
    end        
    flash[:notice] = "SMS sent to #{mobile_numbers.join(', ')}."
    redirect_to admin_quote_responses_path(@quote)
  end

  # GET /quotes/:id/closing_form
  def closing_form
    @quote = Quote.find(params[:id])
  end

  # POST /quotes/:id/close
  def close
    @quote = Quote.find(params[:id])
    unless @quote.update_attributes(params[:quote])
      flash[:notice] = "Error in closing"
    end
    redirect_to admin_quotes_path
  end

  # POST
  def search
    search = ActsAsXapian::Search.new([Quote], params[:q], :limit => 10)
    @total_results = search.matches_estimated
    @suggested_query = search.spelling_correction
    @words_to_highlight = search.words_to_highlight
    @quotes = search.results.collect { |result| result[:model] }
    @quotes = @quotes.paginate :page => params[:page], :per_page => 10

    @search_result = true
    render :action => 'index'
  end

  protected

  def submitted_quotes
    rfqs = Quote.where(:is_booked => false).where('status != ?', 'CANCELLED')
    rfqs.sort_by(&:created_at).reverse
  end

  def booked_quotes
    Quote.where(:is_booked => true).all
  end

  def give_emails(params_hash)
    params_hash.present? ? params_hash.to_h.find_all{ |e| e[1] == "on"}.collect{ |e| e[0]}.join(', ') : ""
  end

  def give_mobile_numbers(params_hash, additional_mobile_numbers, country_code=nil)
    mobile_numbers = params_hash.present? ? params_hash.to_h.find_all{ |e| e[1] == "on"}.collect{ |e| e[0]} : []
    mobile_numbers = mobile_numbers.map{|number| TranstechHelper.normalize_phone(number).to_i}
    if additional_mobile_numbers.present?
      mobile_numbers += additional_mobile_numbers.split(',').map{||number| TranstechHelper.normalize_phone(number, false, country_code).to_i}
    end
    mobile_numbers.select(&:present?).uniq
  end

end
