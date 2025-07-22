class DashboardController < ApplicationController
  before_action :only => [:index, :quick_search]  {|c| c.authorize_filter(nil, skip_check=true)}
  before_action :login_required,                    :except => [:feedback, :help, :submit_feedback]
  before_action :set_menu_to_settings,              :only   => [:settings, :search, :quick_search]
  before_action :set_menu_to_home,                  :except => [:settings, :feedback, :help, :submit_feedback, :search, :quick_search]
  before_action :set_second_level_menu_to_settings, :only   => [:settings, :search, :quick_search]
  before_action :redirect_if_mobile,                :except => [:feedback]
  before_action :set_body_id_for_feedback,          :only   => [:feedback, :submit_feedback]

  def index
    Rails.logger.info "request.host: #{request.host}"
    Rails.logger.info "X-Forwarded-Host: #{request.headers['X-Forwarded-Host']}"
t0 = Time.now
    respond_to do |format|
      format.html do 
Rails.logger.info "########## dashboard start #{current_user.email} #{t0}"
        @dashboard_searches = current_user.all_saved_searches.all
Rails.logger.info "########## dashboard after searches #{current_user.email} #{Time.current} [#{Time.current - t0}]"
        @messages = current_user.received_messages.inbox[0..49]
Rails.logger.info "########## dashboard after messages #{current_user.email} #{Time.current} [#{Time.current - t0}]"
        if shipper?
          render :action => "index.html.erb"
        elsif service_provider?
          render :action => "service_provider_dashboard.html.erb"
        elsif
          redirect_to messages_path
        end
      end
      format.mobile
    end
  end

  def feedback
    render_facebox_block
  end

  def submit_feedback
    unless params[:name].blank? && params[:email].blank? && params[:suggestion].blank?
      user, company = current_user ? [current_user, current_user.employed_by] : [User.shipx_admin, Company.transtech]
      body = "<strong> Page: #{params[:c]}/#{params[:a]}</strong>"
      body << "<br /><strong> Login: #{current_user.login}</strong>" if current_user
      body << "<br /><strong> User: #{params[:name]} </strong>"
      body << "<br /><strong> Email: #{params[:email]} </strong>"
      body << "<hr /> <strong> Suggestion: </strong> #{params[:suggestion]}"
      message = company.message_details.build(
                :subject => 'User Feedback',
                :body => body,
                :sender => user,
                :recipient => Company.transtech.facilities.primary)
      if message.save
      else
        logger.info "############ Error is feedback submit"
      end
    end

    respond_to do |format| 
      format.html
      format.js
    end
  end

  def quick_search
    query = params[:q]
    results , _type = nil
    if query.present? && query.size > 3
      if query =~ /^R(\d+)/i
        _query = query.slice(1..-1).to_i
        _type  = :quote
        obj    = search_requests_for(_query, _type)
      elsif service_provider? && query =~ /^C/i
        _query = query.slice(1..-1)
        _type  = :challan
        obj    = search_challans_for(_query, _type)
      elsif service_provider? && query =~ /^M/i
        _type  = :manifest
        obj    = search_manifests_for(query, _type)
      end

      if obj.blank?
        _type = :lr
        obj   = search_lrs_for(query, _type).presence ||
                 search_lrs_through_consignment_invoice_columns(query, _type).presence ||
                 xapian_search_lrs_for(query, _type)
      end

      if obj.present? 
        if shipper?
          case _type
          when :quote then redirect_to quote_path(obj.id)
          when :lr    then redirect_to consignment_path(obj.id)
          end
        else
          case _type
          when :quote    then redirect_to quote_path(obj.id, get_response_for_quote(obj))
          when :challan  then redirect_to procurement_challan_path(obj.response_id, obj)
          when :lr       then redirect_to consignment_path(obj.id)
          when :manifest then redirect_to manifest_path(obj.id)
          end
        end
      else
        flash[:notice] = 'No search results found.'
        redirect_to (request.referer || dashboard_path)
      end
    else
      flash[:notice] = 'No search results found.'
      redirect_to (request.referer || dashboard_path)
    end
  end

  def search
    if params[:q].present? && params[:q].size > 4
      query, search = params[:q], nil
      @type = :lr
      logger.info "##### lr #{query}"
      search = ActsAsXapian::Search.new([Lr], query, :limit => 10) #in case of outsourced both parent and child will have same number + canceled
      _flag = true
      begin
        search.results
      rescue IOError => e
        _flag = false
      end

      if _flag && search.results.blank?
        if query =~ /^R(\d+)/i # ie, this is quote search
          query = $1
          logger.info "##### request #{query}"
          search = ActsAsXapian::Search.new([Quote], query, :limit => 1)
          @type = :quote
        elsif service_provider? && query =~ /^C/i #ie, this is challan search
          query = query.slice(1..-1)
          logger.info "##### challan #{query}"
          search = ActsAsXapian::Search.new([Challan], query, :limit => 1)
          @type = :challan
        elsif service_provider? && query =~ /^M/i #ie, this is challan search
          query = "service_provider:#{current_company.id} #{query}"
          logger.info "##### manifest #{query}"
          search = ActsAsXapian::Search.new([Manifest], query, :limit => 1)
          @type = :manifest
        end
      end

      filter_results(search.results) if _flag
      unless @search_result
        if @type == :lr
          #This is to make sure that archived lrs are not ignored if queried by exact id or number.
          lr = Lr.find_by_id(query) || Lr.find_by_number(query)
          _results = _flag ? search.results : []
          _results << {:model => lr} if lr.present?
        end
        filter_results(_results) if _flag
      end

      if @search_result == true
        if shipper?
          if @type == :quote
            redirect_to quote_responses_path(@quote.id)
          elsif @type == :lr
            redirect_to consignment_path(@consignment.id)
          end
        else
          if @type == :quote
            redirect_to quote_response_path(@quote.id, @response) # using id for response gives us not found error
          elsif @type == :challan
            redirect_to procurement_challan_path(@challan.response_id, @challan)
          elsif @type == :lr
            redirect_to consignment_path(@consignment.id)
          elsif @type == :manifest
            redirect_to manifest_path(@manifest.id)
          end
        end
      else
        flash[:notice] = 'No search results found.'
        redirect_to (request.referer || dashboard_path)
      end
    else
      flash[:notice] = 'No search results found.'
      redirect_to (request.referer || dashboard_path)
    end
  end

  # TODO Not very secure method
  def performance_rating
    @company_relationship = CompanyRelationship.find(params[:c]) if params[:c].present?
    @service_provider = Company.find(params[:s]) if params[:s].present?
    render_facebox_block
  end

  def fetch_contracts
    @contract_type = params[:contract_type] == "buy_side" ? "VENDOR" : "CUSTOMER"
    
    company_id = @contract_type == "VENDOR" ? params[:ven_id] : params[:cus_id]
    company = Company.find_by_id(company_id)

    contracts = company.fetch_contract_list(@contract_type, current_company)
    render json: {contracts: contracts}
  end

  def bulk_recompute_form

  end

  def bulk_recompute
    begin
      contract_id = params[:contract_id] if params[:contract_id].present?
      cus_or_ven_id = params[:customer_id].present? ? params[:customer_id] : params[:vendor_id]
      cus_or_ven_name = params[:customer_name].present? ? params[:customer_name] : params[:vendor_name]
      contract_type = params[:contract_type] == "buy_side" ? "VENDOR" : "CUSTOMER"
      confirm = params[:confirm]
      
      if confirm == "true"
          if !cus_or_ven_id.present?
             flash[:error] = "Customer/Vendor should be selected to Recompute."
          elsif !contract_id.present? && !params[:date_range_type].present?
            flash[:error] = "Either Contract or Date Range should be selected to Recompute."
          elsif contract_id.present? || cus_or_ven_id.present?
            start_date_and_end_date_should_be_in_range(params[:date_range_type], params[:start_date], params[:end_date])
            valid_start_date, valid_end_date = get_date_range(params[:date_range_type], params[:start_date], params[:end_date])

            recompute_attrs = {}
            recompute_attrs["contract_id"]     = contract_id
            recompute_attrs["cus_or_ven_id"]   = cus_or_ven_id
            recompute_attrs["contract_type"]   = contract_type
            recompute_attrs["date_range_type"] = params[:date_range_type].presence
            recompute_attrs["start_date"]      = valid_start_date.presence
            recompute_attrs["end_date"]        = valid_end_date.presence

            validate_bulk_recompute_request_criteria(recompute_attrs)

            @async_request = AsyncRequest.new(:criteria => ActiveSupport::JSON.encode(recompute_attrs), :request => "Bulk Recompute Rate",
                                                        :creator_company_id => current_company.try(:id), :creator_id => current_user&.id, :updater_id => current_user&.id,
                                                        :remarks => "", :status => AsyncRequest::STATUS_INITIAL)

            if @async_request.save!
              flash[:success] =  "Recompute Request submitted for processing. Please check status after some time." 
              if SidekiqWorker.is_worker_active?(AsyncRequestProcessRequestWorker)
                Rails.logger.info("DashboardController---bulk_recompute---AsyncRequestProcessRequestWorker---")
                AsyncRequestProcessRequestWorker.set(queue: 'addnl').perform_async(@async_request.id, current_user.id)
              else
                Rails.logger.info("DashboardController---bulk_recompute---DelayedJob---")
                @async_request.send_later_with_options({queue: 'async'}, :process_request, current_user)
              end
            else
               flash[:error] = "Could not process request. Please contact support or try again later."
            end
          end
      end
      if flash[:error].present?
        redirect_to bulk_recompute_form_path(type: params[:contract_type].presence, cus_or_ven_id: cus_or_ven_id.presence, cus_or_ven_name: cus_or_ven_name.presence, contract_id: contract_id.presence )
      else
        redirect_to bulk_recompute_form_path
      end
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        if flash[:error].present?
         redirect_to bulk_recompute_form_path(type: params[:contract_type].presence, cus_or_ven_id: cus_or_ven_id.presence, cus_or_ven_name: cus_or_ven_name.presence, contract_id: contract_id.presence )
        else
          redirect_to bulk_recompute_form_path
        end
      end
    end

  def get_date_range(date_range_type, start_date, end_date)
    today = Date.today

    case date_range_type
      when 'date_range'
        start_date = start_date.to_date
        end_date = end_date.to_date
      when 'yesterday'
        start_date = today - 1
        end_date = start_date
      when 'last_week'
        start_date = today - today.cwday - 6 # to start the week on sunday replace today.cwday with (today.wday -1) for this value it will be  today - today.wday - 7
        end_date = today - today.cwday # to start the week on sunday today - today.wday - 1
      when 'last_month'
        start_date = (today.month > 1) ? Date.new(today.year, today.month - 1, 1) : Date.new(today.year - 1, 12, 1)
        end_date = (today.month > 1) ? Date.new(today.year, today.month - 1, -1) : Date.new(today.year - 1, 12, -1)
      when 'today'
        start_date = today.to_date
        end_date = today.to_date
      when 'this_week'
        start_date = today - today.cwday + 1
        end_date = today - today.cwday + 7
      when 'this_month'
        start_date =  Date.new(today.year, today.month, 1)
        end_date =  Date.new(today.year, today.month, -1)
      when 'last_30_days'
        start_date = today - 30
        end_date = today
      else
        start_date = 3.month.ago.to_date
        end_date = today
      end

    return start_date, end_date
end

  def start_date_and_end_date_should_be_in_range(date_range_type, start_date, end_date)
    raise ShipxException.new("Please select Date", self) if (date_range_type.present? && date_range_type == "date_range") && (!start_date.present? || !end_date.present?)
    raise ShipxException.new("Please Select only Past Date.",self) if end_date.present? && end_date.try(:to_date) > Date.today

    if date_range_type == 'date_range'
      begin
        valid_start_date = start_date.to_date
        valid_end_date   = end_date.to_date
      rescue => exception
        raise ShipxException.new("Invalid date format. Please select date from calendar",self)
        return
      end
    end

    if end_date.present? && start_date.present? && date_range_type == 'date_range'
      raise ShipxException.new("Start date and End date should not have a difference of more than 31 days", self) if (end_date.to_date - start_date.to_date).to_i > REPORT_DATE_RANGE
    end
  end

  def validate_bulk_recompute_request_criteria(recompute_attrs)
    params = ActiveSupport::JSON.encode(recompute_attrs)
    @async_request = AsyncRequest.where(criteria: params)

    raise ShipxException.new("Recompute Request with same criteria is in processing. Please wait", self) if @async_request.present? && @async_request.last.status == AsyncRequest::STATUS_PROCESSING
  end

  def email_multiple_lrs_form

  end

  def email_multiple_lrs
    lr_numbers = params[:lrs_numbers].split(/\s*[,;]\s* | \s{2,} | \t | [\r\n]+ /x) if params[:lrs_numbers].present?

    if SidekiqWorker.is_worker_active?(GenerateCompanyPdfWorker)
      Rails.logger.info("dashboard-controller---GenerateCompanyPdfWorker---")
      check_flag = GenerateCompanyPdfWorker.perform_async(current_company.id, current_user.id, params[:email_ids], params[:file_type], params[:attachment_as_link], lr_numbers)
      if params[:email_ids].present? && lr_numbers.present? && check_flag
        flash[:notice] = "Job was sucessfully submitted to send email request"
      else
        flash[:error] = "Please provide Email IDs"
      end
    else
      Rails.logger.info("dashboard-controller---delayed-job---")
      if params[:email_ids].present? && lr_numbers.present? && current_company.delay.generate_pdf_and_send_email([params[:email_ids]].flatten, current_company, current_user, params[:file_type], params[:attachment_as_link], lr_numbers)
        flash[:notice] = "Job was sucessfully submitted to send email request"
      else
        flash[:error] = "Please provide Email IDs"
      end
    end


    redirect_to dashboard_path
  end

  private

  def set_second_level_menu_to_settings
    @show_second_level_menu = true
    if service_provider? || shipper?
      @selected_nav_link = "settings"
    elsif current_user.is_tt?
      @selected_nav_link = "admin/settings"
    end
  end

  def get_response_for_quote(quote)
    _responses = quote.quote_service_provider_responses.select { |r| r.service_provider_id == current_company.id }
    _responses.detect{|r| r.is_booked?}.presence || _responses.last
  end

  def search_requests_for(r_id, _type)
    _results = Request.where(id: r_id).all
    quick_search_results_filter(_type, _results)
  end

  def search_challans_for(number, _type)
    _results = Challan.where(number: number).all
    quick_search_results_filter(_type, _results)
  end

  def search_manifests_for(number, _type)
    _results = current_company.manifests.where(number: number).all
    quick_search_results_filter(_type, _results)
  end

  def search_lrs_for(number, _type)
    _results = TransportOrder.where(number: number).uncanceled.all
    quick_search_results_filter(_type, _results)
  end

  def search_lrs_through_consignment_invoice_columns(search_term, _type)
    match_invoice_num = ConsignmentInvoice.where(invoice_number: search_term)
    match_do_num      = ConsignmentInvoice.where(delivery_order_number: search_term)
    objs   = ConsignmentInvoice.find_by_sql(match_invoice_num.to_sql + ' UNION ' + match_do_num.to_sql).flatten.compact.uniq.map(&:lr).uniq
    quick_search_results_filter(_type, objs)
  end

  def xapian_search_lrs_for(search_term, _type)
    search = ActsAsXapian::Search.new([Lr], search_term, limit: 10)
    results = search.try(:results).presence
    results = results.collect { |r| r[:model] } if results.present?
    
    filtered_results = results.presence && quick_search_lr_results_filter(results, check_for_related_lrs: false)
    return filtered_results
  
  rescue => e
    Rails.logger.error("=========================================================================================================================Error in xapian_search_lrs_for: #{e.message}============================================================================================================")
    Rails.logger.debug(">>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>Backtrace:\n#{e.backtrace.join("\n")}>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>")
    if e.message.include?("Xapian database not opened")
      # Log the error and return an empty array
      logger.error("Xapian index not available: #{e.message}")
      []
    end
  end

  def quick_search_results_filter(type, search_results)
    return nil unless search_results.present?
    if shipper?
      if type == :quote
        obj = search_results.detect { |e| e.shipper_id == current_company.id }
      elsif type == :lr
        obj = quick_search_lr_results_filter(search_results, check_for_related_lrs=true)
      end
    elsif service_provider?
      if type == :quote
        obj = search_results.detect { |e| e.serving_service_providers.include?(current_company.id) }
      elsif type == :challan
        search_results = search_results.select(&:present?).reject(&:canceled?)
        obj = search_results.detect { |e| e.shipper_id == current_company.id }
      elsif type == :manifest
        obj = search_results.detect { |e| e.service_provider_id == current_company.id }
      else
        obj = quick_search_lr_results_filter(search_results, check_for_related_lrs=true)
      end
    end
    return obj
  end

  def quick_search_lr_results_filter(search_results, check_for_related_lrs=true)
    search_results = search_results.select(&:present?)
    if check_for_related_lrs
      search_results = search_results.map{|lr| quick_search_related_lr_results(lr) }.compact
                        .uniq.flatten.select{|lr| lr.is_a?(Lr)} 
      search_results = search_results.select(&:present?)
    end

    obj = nil
=begin
    if shipper?
      obj = search_results.detect { |e| e.shipper_id == current_company.id } || 
                search_results.detect { |e| [e.consignee_company_id, e.consignor_company_id].include?(current_company.id) }
    elsif service_provider?
      obj = search_results.detect { |e| e.service_provider_id == current_company.id }
    end
=end
    if shipper?
      obj = search_results.sort_by(&:id).select{ |e| e.shipper_id == current_company.id }.try(:last) || search_results.sort_by(&:id).select{ |e| [e.consignee_company_id, e.consignor_company_id].include?(current_company.id) }.try(:last)
    elsif service_provider?
      obj = search_results.sort_by(&:id).select{ |e| e.service_provider_id == current_company.id }.try(:last)
    end

  end

  def quick_search_related_lr_results(lr)
    if lr.is_a?(Lr)
      [lr, lr.outsourced_from_lr, lr.outsourced_lr, lr.secondary_transport_order]
    elsif lr.is_a?(Challan)
      lr.requestable.is_a?(Lr) && lr.requestable.outsourced? ? [lr.requestable] : []
    end
  end

  def filter_results(results)
    entity = results.collect { |result| result[:model] }
    if shipper?
      if @type == :quote
        @quote = entity.select { |e| e.shipper_id == current_company.id }.first
      else
        @consignment = entity.detect { |e| e.present? && !e.canceled? && e.shipper_id == current_company.id } || 
                          entity.detect { |e| e.present? && !e.canceled? && [e.consignee_company_id, e.consignor_company_id].include?(current_company.id) }
                      
      end
      @search_result = true if @quote.present? || @consignment.present?
    elsif service_provider?
      if @type == :quote
        @quote    = entity.select { |e| e.serving_service_providers.include?(current_company.id) }.first
        @response = @quote.quote_service_provider_responses.select { |r| r.service_provider_id == current_company.id } if @quote.present?
      elsif @type == :challan
        @challan = entity.detect { |e| e.present? && !e.canceled? && e.shipper_id == current_company.id } || 
                          entity.detect { |e| e.present? && !e.canceled? && [e.consignee_company_id, e.consignor_company_id].include?(current_company.id) }

      elsif @type == :manifest
        @manifest = entity.first
      else
        @consignment = entity.detect { |e| e.present? && !e.canceled? && e.service_provider_id == current_company.id }
      end
      @search_result = true if (@quote.present? && @response.present?) || @consignment.present? || @challan.present? || @manifest.present? # common one for shipper & service_provider
    end
  end

  def set_body_id_for_feedback
    if !current_user || current_user.blank?
      @body_id = 'body-logged-out'
    end # default value is set from application controller.
  end
end
