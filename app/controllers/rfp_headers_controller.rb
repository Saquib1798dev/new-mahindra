class RfpHeadersController < DesktopController
  before_action :set_menu_to_proposals
  before_action :find_proposal_request_header, only: [:show, :edit, :update, :destroy,
                                                      :full, :full_save, :close, :service_providers,
                                                      :lanes, :respondable_requests,
                                                      :email_reminders_form, :email_reminders,
                                                      :add_service_provider_form, :add_service_provider]
  before_action :only => [:index, :requested, :received, :search, :search_received, :new, :create, :update, :edit, :destroy] {|c| c.authorize_filter([:view_initiated_rfps, :view_received_rfps]) }
  def index
    redirect_to (shipper? || mediator_for_atleast_one_company?) ? requested_rfp_headers_path : received_rfp_headers_path
  end

  # Requested RFP headers listing
  def requested
    @rfp_headers = current_user.requested_proposal_request_headers(params[:page])
  end

  # Received RFP headers listing
  def received
    @rfp_headers = current_user.received_proposal_request_headers(params[:page])
  end

  def search
    @display_query = params[:q]
    @referer = params[:referer]
    @search_result = true
    query = "(service_provider:#{current_company.id}) #{params[:q]}"
    @rfp_headers = ActsAsXapian::Search.new([ProposalRequestHeader], query, sort_by_ascending: false).results.collect { |result| result[:model] }.paginate(per_page: DEFAULT_SEARCH_PAGE_SIZE)
    render action: "requested"
  end

  def search_received
    @display_query = params[:q]
    @referer = params[:referer]
    @search_result = true
    query = "'#{current_user.employed_by.name}' #{params[:q]}"
    @rfp_headers = ActsAsXapian::Search.new([ProposalRequestHeader], query, sort_by_ascending: false).results.collect { |result| result[:model] }.select { |rfp_header|
      rfp_header.proposal_responses.where("responses.service_provider_id" => current_user.employed_by_id).count.nonzero?
    }.paginate(per_page: DEFAULT_SEARCH_PAGE_SIZE)
    render action: "received"
  end

  # responses listed grouped by service providers
  def service_providers
    @service_providers = @rfp_header.proposal_responses.map { |response| response.service_provider }.sort.uniq
  end

  # all lanes within a RFP or lanes relevant for a service provider, viewed by sender
  def lanes
    @proposal_requests = @rfp_header.proposal_requests
    if params[:service_provider_id].present?
      @service_provider = Company.find(params[:service_provider_id])
      @proposal_requests = @proposal_requests.
        joins(:proposal_responses).
        where("responses.service_provider_id" => params[:service_provider_id]).
        where("responses.status != ?", Response::CANCELED).
        sort.uniq
    end
  end

  # all requests/lanes received as viewed by transporter
  def respondable_requests
    @proposal_requests = @rfp_header.proposal_requests.
      joins(:proposal_responses).
      where("responses.service_provider_id" => current_user.employed_by_id).
      sort.uniq
  end

  def new
    @rfp_header = ProposalRequestHeader.new(review_before_sending: true)
    @quote = @rfp_header.proposal_requests.build(is_full_load: false,
                                                 enroute_location_type: Lane::NO_ENROUTE_LOCATION,
                                                 requester_id: current_company_id)
    @quote.consignment_contents.build
  end

  def create
    @rfp_header = ProposalRequestHeader.new(params[:rfp_header].
                                            merge({requester_id: current_user.employed_by_id}))

    if @rfp_header.save
      flash[:success] = 'RFP created'
      redirect_to full_rfp_header_path(@rfp_header)
    else
      render :new
    end
  end

  def full
    lane = @rfp_header.proposal_requests.build(is_full_load: true,
                                               requester_id: current_company_id)
    lane.consignment_contents.build
    @lanes = [lane]
  end

  def full_save
    @rfp_header.direction = params[:rfp_header][:direction]
    common_params = {
      requester_id: @rfp_header.requester_id,
      additional_contact_name: @rfp_header.additional_contact_name,
      additional_email: @rfp_header.additional_email,
      additional_mobile: @rfp_header.additional_mobile
    }
    @lanes = []
    lane_common_address_params = nil
    lanes_list_params = nil
    if @rfp_header.direction == ProposalRequestHeader::OUTBOUND
      lane_common_address_params = params[:proposal_request]
      lanes_list_params = params[:rfp_header][:lane_destinations]
    else
      lane_common_address_params = params[:proposal_request]
      lanes_list_params = params[:rfp_header][:lane_origins]
    end

    lanes_list_params.each { |lane_params|
      lane = @rfp_header.proposal_requests.build(lane_common_address_params.merge(params[:proposal_request]).merge(lane_params).merge(common_params))
      lane.current_user = current_user
      lane.ready_for_pickup_at = @rfp_header.starts_at
      @lanes << lane
    }

    if @rfp_header.save
      flash[:notice] = "Lanes saved to RFP #{@rfp_header.reference}"
      redirect_to rfp_headers_path
    else
      render :full
    end
  end

  def edit
  end

  def update
    if @rfp_header.update_attributes(params[:rfp_header])
      flash[:success] = 'RFP updated'
      redirect_to rfp_headers_path
    else
      render action: "edit"
    end
  end

  def show
  end

  def destroy
    @rfp_header.destroy
    flash[:success] = "RFP deleted"
    redirect_to(rfp_headers_path)
  end

  def close
    @rfp_header.mark_closed_offline
    flash[:success] = "RFP is being closed"
    redirect_to(rfp_headers_path)
  end

  def email_reminders_form
    render_facebox_block
  end

  def email_reminders
    if SidekiqWorker.is_worker_active?(ReminderToServiceProviderWorker)
      Rails.logger.info("rfp_headers_controller---email_reminders---ReminderToServiceProviderWorker")
      ReminderToServiceProviderWorker.perform_async(@rfp_header.id, params[:to], params[:message])
    else
      Rails.logger.info("rfp_headers_controller---email_reminders---Delayed Job")
      QuoteMailer.delay.reminder_to_service_provider(@rfp_header, params[:to], params[:message])
    end
    flash[:notice] = "Email reminders sent"
    redirect_to rfp_headers_path
  end

  def add_service_provider_form
    respond_to do |format|
      format.js { render_facebox_block }
    end
  end

  def add_service_provider
    service_provider = current_user.employed_by.vendors.find(params[:service_provider_id])
    if service_provider.present?
      @rfp_header.proposal_requests.each { |lane|
        lane.add_service_provider!(service_provider, params[:mediator_id])
      }
      flash[:notice] = "Service provider #{service_provider.name} added to all lanes of RFP #{@rfp_header.reference}"
    end
    redirect_to rfp_headers_path
  end

  protected

  def find_proposal_request_header
    @rfp_header = ProposalRequestHeader.find(params[:id])
  end
end
