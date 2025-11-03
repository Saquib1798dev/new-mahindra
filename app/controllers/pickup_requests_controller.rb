class PickupRequestsController < DesktopController
  before_action :only => [:load_shipper_details]  {|c| c.authorize_filter(nil, skip_check=true)}
  before_action :service_provider_login_required, :except => [:cancel_form, :cancel,:show]
  before_action :login_required, :only => [:cancel_form, :cancel,:show,:edit_reference_number,:update_reference_number]
  before_action :only => [:new, :create] {|c| c.authorize_filter(:create_pickup_request) }
  before_action :set_menu_to_bookings
  before_action :get_quote, :only => [:cancel_form, :cancel, :procure, :edit_reference_number,:update_reference_number, :show_comparison_of_charges]

  filter_access_to [:new, :create], :model => 'Quote'

  def index
    redirect_to dashboard_quotes_path
  end
  
  def new
    @quote = Quote.new(:is_service_provider_created_request => true)
    @quote.consignment_contents.build
  end

  def create
    @quote = Quote.new(params[:quote])
    quote_from_params = @quote
    @quote.service_option_id = ProvidedServiceOption.find_by_id(params[:quote][:service_option_id]).try(:service_option_id)
    @quote.skip_unit_validation = true if params[:quote][:is_full_load]
    @quote.current_user = current_user
    consignment_contents = @quote.consignment_contents
    if params[:quote][:requester_id].present?
      if @quote.save
        @quote.reload
        @quote.consignment_contents << consignment_contents
        _response = @quote.booked_response
        #testcase1

        #sidekiq
        if SidekiqWorker.is_worker_active?(GetAndAssignServiceLaneWorker)
          Rails.logger.info("pickuprequest-controller---GetAndAssignServiceLaneWorker---")
          GetAndAssignServiceLaneWorker.perform_in(15.seconds, _response.id) if @quote.quote? && _response.present?
        else
          Rails.logger.info("pickuprequest-controller---get_and_assign_service_lane---")
          _response.send_later(:get_and_assign_service_lane) if @quote.quote? && _response.present?
        end
        if @quote.is_booked
          flash[:notice] = create_safe_text_with_link("Pickup request", @quote.pickup_request_number, pickup_request_path(@quote), "was created successfully.")
          #flash[:notice] = "Pickup request #{ActionController::Base.helpers.link_to(@quote.number, quote_path(@quote))} was created successfully."
          # if @quote.can_be_consolidated_with_other_requests?
          #   redirect_to consolidation_quote_path(@quote.id)
          # else
            if @quote.is_full_load? 
              redirect_to dashboard_quotes_path
            else
              redirect_to bookings_quotes_path(:system_request_type => "CONSIGNMENT",:date_criteria => "all" ,:type => "all")
            end
          # end
        else
          flash[:notice] = create_safe_text_with_link("Request", @quote.number, quote_path(@quote), "was created successfully.")
          redirect_to initiated_quotes_quotes_path
        end
      else
        @quote = quote_from_params
        @quote.service_option_id = params[:quote][:service_option_id]
        render :action => 'new'
      end
    else
      flash[:error] = "Please select shipper"
      @quote = quote_from_params
      @quote.service_option_id = params[:quote][:service_option_id]
      render :action => 'new'
    end
  end

  def edit_reference_number
    render_facebox_block
  end

  def update_reference_number
    @quote.invoice_number = params[:quote][:number]
    @quote.save!
    redirect_to pickup_request_path(@quote.id)
  end

  def show
     @quote = Quote.find_by_id(params[:id])
     @quote = ([@quote.booked_response.try(:service_provider_id), @quote.shipper_id].include?(current_company_id) ? @quote : nil) if @quote.present? && @quote.is_booked?
     @response = @quote.try(:booked_response)
     @type = params[:type]
     @date_criteria = params[:date_criteria]
     @system_request_type = params[:system_request_type]
     @supplementary_service_orders = @quote&.supplementary_service_orders
  end

  def get_quote
    @quote = current_user.find_quote(params[:id])
    if @quote.blank?
      redirect_to_referer_or_default(bookings_quotes_path)
    end
  end

  def load_shipper_details
    @datas = Quote.fetch_primary_shipper(params,current_user)
    respond_to do |format|
      format.json{render json: {data: @datas }}
    end
  end

  def show_comparison_of_charges
    _quote =  @quote.quote? ? @quote : @quote&.requestable
    if _quote.indent_for_shipx_customer?
      @responses = [_quote.responses.last]
    else
      @responses = QuoteServiceProviderResponse.where(request_id: [_quote&.id] << _quote&.procurement_requests.map(&:id), is_booked: true)
    end
    sell_side_total_charge = _quote&.procurement_requests.map(&:booked_response).compact.map{ |res| res.total_charge.to_f}.sum
    @charge_line_items_from_challan = _quote&.procurement_requests.last&.challan&.get_charge_line_items if _quote&.procurement_requests.last&.booked_response&.charge_line_items.blank?
    @challan = _quote&.procurement_requests.last&.challan
    buy_side_total_charge  = _quote.indent_for_shipx_customer? ? _quote&.responses.last&.total_charge.to_f  : _quote&.booked_response&.total_charge.to_f
    @margin     = ((buy_side_total_charge - sell_side_total_charge)/sell_side_total_charge)*100 if sell_side_total_charge > 0.0 && buy_side_total_charge > 0.0
    render_facebox_block
  end

end
