# == Schema Information
#
# Table name: responses
#
#  id                                     :integer          not null, primary key
#  request_id                             :integer
#  service_provider_id                    :integer
#  total                                  :decimal(12, 3)
#  pickup_at                              :datetime
#  delivery_at                            :datetime
#  status                                 :string(255)
#  creator_id                             :integer
#  updater_id                             :integer
#  created_at                             :datetime
#  updated_at                             :datetime
#  terms_and_conditions                   :text
#  route_description                      :text
#  option_number                          :integer
#  is_booked                              :boolean          default(FALSE)
#  transit_time                           :string(255)
#  number_of_stops                        :string(255)
#  routing_information                    :string(255)
#  serving_facility_id                    :integer
#  shipx_commission                       :integer
#  additional_notes                       :text
#  is_service_tax_included                :boolean          default(FALSE)
#  type_of_truck                          :string(255)
#  free_detention_time                    :string(255)
#  detention_charge                       :string(100)
#  is_transhipment_with_other_consignment :boolean          default(FALSE)
#  is_exclusive_of_hamali_charges         :boolean          default(TRUE)
#  fohv_percentage                        :decimal(12, 3)
#  expires_at                             :datetime
#  is_full_load_response                  :boolean
#  number_of_trucks_suggested             :integer
#  unit_for_rate_calculation              :string(10)
#  delivery_facility_id                   :integer
#  type                                   :string(30)
#  contract_id                            :integer
#  rating_rule_id                         :integer
#  mediator_id                            :integer
#  refined_response_id                    :integer
#  is_response_for_self_request           :boolean          default(FALSE)
#  provided_service_option_id             :integer
#  reason_for_reject                      :string(15)
#  reason_for_reject_additional_text      :string(255)
#  advance_hire_percentage                :decimal(12, 3)
#
# Indexes
#
#  index_quote_service_provider_responses_on_quote_id  (request_id)
#  index_responses_on_mediator_id                      (mediator_id)
#  index_responses_on_refined_response_id              (refined_response_id)
#  index_responses_on_status_and_mediator_id           (status,mediator_id)
#  index_responses_on_status_and_service_provider_id   (status,service_provider_id)
#

class ResponsesController < DesktopController
  before_action :shipper_login_required,          :except => [:new,:multi_freight_charge_entry, :create, :add_service_provider, :edit, :update, :show, :compare, :refine, :create_refined_response, 
                                                              :index, :book, :done, :send_after_review,:procurement_request_multiple_vendor, :destroy, :reject, :decline, :print, :direct_book]
  before_action :customer_login_required,         :only   => [:new,:multi_freight_charge_entry, :create, :add_service_provider, :edit, :update, :show, :compare, :refine, :create_refined_response, 
                                                              :index, :book, :done, :send_after_review, :destroy, :reject, :decline]
  before_action :get_quote,                       :except => [:multi_freight_charge_entry]
  before_action :get_response,                    :only   => [:show, :edit, :update, :book, :done, :send_after_review, :destroy, :reject, :decline, :print, :direct_book]
  before_action :load_current_company_meta,                       :except => [:multi_freight_charge_entry]
  before_action :set_menu,                       :except => [:multi_freight_charge_entry]
  before_action :localize_expires_at,             :only   => [:update, :create ] # replace "/" with "-" in dates.
  before_action :get_service_provider_id,         :only   => [:new, :create, :add_service_provider]
  before_action :only => [:index] {|c| c.authorize_filter([:procure_against_consignment, :procure_against_manifest, :view_initiated_rfps])}

  def index
    responses    = @quote.responses.where(:status => ['initialized', 'responded', 'under_review', 'closed', 'rejected', 'declined']).includes(:service_provider, :permissions).sort_by(&:index_view_sorter)
    c_id         = current_company_id
    @responses   = responses.select { |r| r.editable?(c_id) }
    @messages    = @quote.all_message_details_for(current_company)
    @requestable = @quote.requestable if @quote.procurement_request?
  end

  def show
    @messages = @quote.all_message_details_for(current_company)
    @old_responses = @response.old_responses
    render :action => "response_new_show",:quote => @quote, :response => @response
  end

  def new
    get_for_full_load_flag(params[:for_full_load])
    @response = @quote.responses.new(:service_provider_id => @service_provider_id,
                                     :mediator_id => @mediator_id,
                                     :is_full_load_response => @for_full_load,
                                     :type_of_truck => @quote.truck_category.try(:name)
                                     )
    set_chargeable
  end

  def create
    @response = @quote.responses.build(:service_provider_id => @service_provider_id,
                                       :mediator_id         => @mediator_id)

    if @response.update_charges(get_response_params(params))
      flash[:notice] = 'Response was successfully created.'
      redirect_to correct_request_responses_path(@quote)
    else
      @for_full_load = @response.is_full_load_response
      set_chargeable
      flash[:error] = "Error in creating response"
      render :action => 'new'
    end
  end

  def add_service_provider
    @quote.add_service_provider!(@service_provider, @mediator_id)
    flash[:notice] = "Service provider #{@service_provider.name} added"
    redirect_to proposal_request_responses_path(@quote.id)
  end

  def edit
    if (shipper? && current_company.show_names) || service_provider?
      get_for_full_load_flag(params[:for_full_load])
      @response.is_full_load_response = @for_full_load
      @response.type_of_truck = @quote.truck_category.try(:name)
      set_chargeable
    else
      flash[:error] = "You don't have access to this page."
      redirect_to correct_request_responses_path(@quote)
    end
  end

  def update
    if (shipper? && current_company.show_names) || service_provider?
      if @response.update_charges(get_response_params(params))
        flash[:notice] = 'Response was successfully updated.'
        if current_company_id == @response.service_provider_id
          if @quote.respond_to?(:proposal_request_header) && @quote.proposal_request_header.present?
            redirect_to respondable_requests_rfp_header_path(@quote.proposal_request_header)
          else
            redirect_to correct_requests_path(@quote)
          end
        else
          redirect_to correct_request_responses_path(@quote)
        end
      else
        set_chargeable
        flash[:error] = "Error in creating response"
        render :action => 'edit'
      end
    else
      flash[:error] = "You don't have access to this page."
      redirect_to correct_request_responses_path(@quote)
    end
  end

  def multi_freight_charge_entry
    response_ids = params[:response_id]
    if response_ids.present?
      response_ids.each do |resid|
        chhash = Hash.new
        response  = Response.find_by_id(resid)
        next unless response.present? && params["freight_value_#{response.id}".to_sym].to_i != 0
        charges = response.return_or_build_charge_line_items(response.request.is_full_load)
        unit_charge = params["freight_value_#{response.id}".to_sym]
        unit_measure = params["unit_measure_#{response.id}".to_sym]
        charges.map{|charg| [charg.unit_charge = unit_charge,charg.unit_measure = unit_measure] if charg.description ==  RatingRule::FREIGHT_CHARGE }
        chhash["charge_line_items_attributes"] = charges.map(&:attributes).index_by{|ch| ch['description']}
        response.charge_line_items = []
        response.update_charges(chhash)
      end
    end
    flash[:notice] = "Freight charge updated successfully"
    redirect_to respondable_requests_rfp_header_path(params[:proposal_request_id])
  end

  def book
    @quote.prepare_for_booking
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def send_after_review
    _status = @quote.load_tendering_procurement_request? ? Response::RESPONDED :  Response::INITIALIZED
    @quote.add_manage_permission_to_ba(@response) if @quote.load_tendering_procurement_request?
    @response.update_attribute(:status, _status)
    flash[:notice] = "Request sent to service provider"
    if !@quote.is_a?(Quote)
      redirect_to proposal_request_responses_path(@quote.id)
    else
      redirect_to correct_request_responses_path(@quote)
    end
  end

  def done
    begin
      if @quote.process_booking_form_and_update(params[correct_request_sym(@quote)], @response)
        flash[:notice] = "Thank you for confirming your request."
        @response.record_accepted_event! if @quote.is_a?(ProposalRequest)
        redirect_to (@quote.is_a?(ProposalRequest) && !@quote.is_booked ? correct_request_responses_path(@quote) : correct_bookings_requests_path(@quote))
      else
        flash[:error] = "Error in processing"
        render :action => "book"
      end
    rescue ShipxException => exception
      # FIXME This should ideally be a new exception class.
      if exception.culprit == "QuoteDoubleBookingException"
        flash[:notice] = 'This request is already booked'
        redirect_to correct_bookings_requests_path(@quote)
        #render :action => "double_booking_exception"
      else
        raise exception
      end
    end
  end

  def procurement_request_multiple_vendor
     @response = @quote.responses.where(:id => params[:response])
     render_facebox_block
  end

  def direct_book
    begin
      if @quote.requester.holds.present?
        flash[:error] = "Shipper is on Hold"
      elsif @quote.book(@response)        
        flash[:notice] = "R#{@quote.id} is booked successfully."
      else
        flash[:error] = "Error in processing"
      end
      redirect_to quotes_path
    rescue ShipxException => exception
      # FIXME This should ideally be a new exception class.
      if exception.culprit == "QuoteDoubleBookingException"
        flash[:notice] = 'This request is already booked'
        redirect_to quotes_path
        #render :action => "double_booking_exception"
      else
        raise exception
      end
    end
  end

  def refine
    @old_response = @quote.responses.where(:id => params[:r_id]).includes(:permissions).first if params[:r_id].present?
    if @old_response.present? && @old_response.can_be_refined? && (@quote.editable?(current_company_id) || @old_response.readable?(current_company_id))
      @response, @charges = @old_response.build_for_refinement
      @for_full_load      = @response.is_full_load_response
    else
      flash[:error] = "Sorry, we are unable to display the page at this time"
      redirect_to correct_requests_path(Quote.new)
    end
  end

  def create_refined_response
    @old_response = @quote.responses.where(:id => params[:r_id]).includes(:permissions).first if params[:r_id].present?
      if @old_response.present? && @old_response.can_be_refined? && (@quote.editable?(current_company_id) || @old_response.readable?(current_company_id))
      @response = @quote.responses.build(:service_provider_id => @old_response.service_provider_id,
                                         :mediator_id         => @old_response.mediator_id,
                                         :type_of_truck       => @old_response.type_of_truck)
      if Response.shipx_transaction { @response.refine_from(@old_response) && @response.update_charges(get_response_params(params)) }
        flash[:notice] = 'Response was successfully refined.'
        if @quote.respond_to?(:proposal_request_header) && @quote.proposal_request_header.present?
          redirect_to respondable_requests_rfp_header_path(@quote.proposal_request_header)
        elsif @quote.quote? ||  @quote.requester_id != current_company_id
          redirect_to correct_requests_path(@quote)
        else
          redirect_to correct_request_responses_path(@quote)
        end
      else
        @for_full_load = @response.is_full_load_response
        set_chargeable
        flash[:error] = "Error in refining response"
        render :action => 'refine'
      end
    end
  end

  def compare
    @are_refined_responses = params["are_refined_responses"].present? ? true : false
    # if is?(COMPANY_REQUESTER, @quote) || is?(COMPANY_MEDIATOR, @quote) We can destroy this by senthil
    #   response_ids = params[:response_ids]
    #   @responses = []
    #   if response_ids
    #     @responses = @quote.responses.where(:id => response_ids).all
    #   end
    #   if @responses.empty?
    #     @responses = @quote.responses.where(:status => "responded")
    #   end
    # elsif is?(COMPANY_SERVICE_PROVIDER, @quote)
    #   if @are_refined_responses
    #     response_ids = params[:response_ids]
    #     @responses = @quote.responses.where(:id => response_ids).where('service_provider_id = ? OR mediator_id = ?', current_company.id, current_company.id).all
    #   else
    #     @responses = @quote.responses_for_comparison_by_service_provider(current_user.employed_by)
    #   end
    # end
    if @quote.requester.try(:id) == current_company_id
      @responses = params[:response_ids].present? ? @quote.responses.where(:id => params[:response_ids]).all : @quote.responses.where(:status => "responded")
    else
      @responses = @quote.responses.where(service_provider_id: current_company_id)
      @responses = @responses.where(:id => params[:response_ids]) if params[:response_ids].present?
    end

    if @quote.respond_to?(:requestable) && @quote.requestable.is_a?(Quote) && !@are_refined_responses
      unless @quote.requestable&.booked_response.present?
       current_quote_responses = @quote.requestable.responses.where(service_provider_id: current_user.employed_by_id).where("responses.status not in (?)", [Response::CANCELED, Response::REFINED]).collect { |response| response if response.request_id == @quote.requestable&.id }.reject{ |response| response.nil?}
       _response  = current_quote_responses.detect(&:responded?) ? current_quote_responses.detect(&:responded?) : current_quote_responses.detect { |r| !r.is_booked }
      else
       _response = @quote.requestable.booked_response
      end
      @responses.unshift(_response)
    end
    if @responses.blank?
      flash[:notice] = 'Sorry, you are not allowed to view it'
      redirect_to correct_requests_path(@quote)
    else
      if @are_refined_responses
        render :action => 'refine_compare'
      else
        render :action => 'compare'
      end
    end
  end

  def reject
    @response.update_attribute(:status, Response::REJECTED)
    @response.record_rejected_event!
    flash[:notice] = "Response rejected"
    if !@quote.is_a?(Quote)
      redirect_to proposal_request_responses_path(@quote.id)
    else
      redirect_to quotes_path
    end
  end


  def decline
    @response.update_attribute(:status, Response::DECLINED)
    flash[:notice] = "Request declined"
    redirect_to rfp_headers_path
  end

  def destroy
    @response.update_attribute(:status, Response::CANCELED)
    flash[:notice] = "Response deleted"
    redirect_to proposal_request_responses_path(@quote.id)
  end

  def print
    print_template_name = @response.print_template(current_company)
    render_print(print_template_name, @response.print_xml, [@response.service_provider_id].compact)
  end

  private

  def get_quote(req_id = params[:quote_id] || params[:proposal_request_id])
    if shipper? || service_provider?
      @quote = current_user.find_request(req_id)
    elsif tt?
      @quote = Request.find(req_id)
    end
    #if @quote.present?
    #  if params[:quote_id] && !@quote.is_a?(Quote) 
    #    @quote = nil 
    #  elsif params[:proposal_request_id] && !@quote.is_a?(ProposalRequest) 
    #    @quote = nil 
    #  end
    #end
    if @quote.blank?
      flash[:error] = "Sorry, we are unable to display the page at this time"
      redirect_to_referer_or_default(correct_bookings_requests_path(Quote.new))
    else
      @quote.current_user = current_user
    end
  end

  def get_response
    response = @quote.responses.where(:id => params[:id]).includes(:permissions).first if params[:id].present?
    if response.present? && response.editable?(current_company_id)
      @response = response
    else
      flash[:error] = "Sorry, we are unable to display the page at this time"
      redirect_to_referer_or_default(correct_bookings_requests_path(Quote.new))
    end
  end

  def set_menu
    if @quote.is_a?(ProposalRequest) 
      set_menu_to_proposals
    elsif @quote.is_booked
      set_menu_to_bookings
    else
      set_menu_to_quotes
    end
  end


  def load_current_company_meta 
    @current_company_is_requester = (current_company.id == @quote.requester_id)
    @current_company_is_mediator = @current_company_is_requester ? false : (current_company.is_mediator_for?(@quote.requester_id)) 
  end

  def get_service_provider_id
    @service_provider_id = params[:service_provider_id].try(:to_i) 
    @mediator_id = params[:mediator_id].try(:to_i) 

    if service_provider? then 
      if (@current_company_is_mediator)
        @mediator_id = current_company.id
      elsif (@current_company_is_requester)
        #Nothing
      else
        @service_provider_id = current_company.id
      end
    end


    @service_provider = ServiceProvider.find_by_id(@service_provider_id) if @service_provider_id.present?

    if (@service_provider.blank?) then 
       flash[:error] = "You don't have access to this page"
       redirect_to correct_request_responses_path(@quote)
    elsif (@current_company_is_mediator)
      company_chain = @service_provider.find_company_chain_from(@quote.requester)
      company_chain_ids  = company_chain.map { |c|  c.id } 

      if company_chain_ids.empty? || !company_chain_ids.include?(current_company.id)
        flash[:error] = "You don't have access to this page"
        redirect_to correct_request_responses_path(@quote)
      end
    end

  end

  def get_response_params(params)
    if @response.is_a?(ProposalResponse)
      hash = params[:proposal_response]
    elsif @response.is_a?(QuoteServiceProviderResponse)
      hash = params[:quote_service_provider_response]
    end
    if hash.blank?
      hash = params[:response]
    end
    hash
  end

  def get_for_full_load_flag(params_flag)
    if params_flag.present?
      for_full_load = params_flag == 'true' ? true : false
    else
      for_full_load = @quote.is_full_load == true ? true : false
    end
    @for_full_load = for_full_load
  end

  def set_chargeable
    @charges    = @response.get_charge_line_items
    @charges    = @charges.present? ? @charges :
                  @response.return_or_build_charge_line_items_without_contract(@for_full_load)
  end

end
