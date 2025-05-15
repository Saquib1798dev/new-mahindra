# == Schema Information
#
# Table name: requests
#
#  id                                  :integer          not null, primary key
#  requester_id                        :integer
#  origin_facility_id                  :integer
#  destination_facility_id             :integer
#  is_pickup_from_door                 :boolean
#  is_drop_to_door                     :boolean
#  pickup_requested_at                 :datetime
#  delivery_requested_at               :datetime
#  status                              :string(255)
#  mode                                :string(255)
#  expires_at                          :datetime
#  creator_id                          :integer
#  updater_id                          :integer
#  created_at                          :datetime
#  updated_at                          :datetime
#  weight_measure                      :string(10)
#  volumetric_weight                   :decimal(12, 3)
#  weight                              :decimal(12, 3)
#  pickup_area                         :string(255)
#  delivery_area                       :string(255)
#  payment_mode                        :string(255)
#  additional_notes                    :string(255)
#  additional_email                    :string(255)
#  consignment_value                   :integer
#  additional_mobile                   :string(20)
#  is_booked                           :boolean          default(FALSE)
#  consignee_company_name              :string(255)
#  origin_input                        :string(255)
#  destination_input                   :string(255)
#  consignor_user_id                   :integer
#  consignee_user_id                   :integer
#  consignor_company_name              :string(255)
#  creator_shipper_facility_id         :integer
#  is_full_load                        :boolean          default(FALSE)
#  number_of_trucks_required           :integer
#  ready_for_pickup_at                 :datetime
#  reason_for_closing                  :integer
#  reason_for_closing_additional_text  :string(255)
#  new_response_entered_flag           :boolean          default(FALSE), not null
#  truck_type_id                       :integer
#  truck_size_id                       :integer
#  truck_category_id                   :integer
#  distance                            :integer
#  o_city_id                           :integer
#  d_city_id                           :integer
#  origin_coordinate_id                :integer
#  destination_coordinate_id           :integer
#  consignor_company_id                :integer
#  consignee_company_id                :integer
#  type                                :string(20)
#  requestable_id                      :integer
#  requestable_type                    :string(25)
#  invoice_number                      :string(20)
#  additional_contact_name             :string(30)
#  parent_request_id                   :integer
#  is_consolidated_request             :boolean          default(FALSE)
#  instructions                        :text
#  documentation_ids                   :text
#  origin_region_radius                :integer
#  destination_region_radius           :integer
#  rfp_start_date                      :date
#  rfp_end_date                        :date
#  rfp_due_date                        :date
#  mediator_id                         :integer
#  enroute_location_type               :string(30)       default("no_enroute_location")
#  number_of_pieces                    :string(20)
#  consignment_contents_count          :integer          default(0)
#  service_option_id                   :integer
#  vehicle_availability_id             :integer
#  weight_updated_manually             :boolean
#  destination_country_code            :string(2)
#  origin_country_code                 :string(2)
#  proposal_request_header_id          :integer
#  target_price                        :decimal(12, 3)   default(0.0)
#  is_roundtrip                        :boolean          default(FALSE)
#  response_uom                        :string(255)
#  consignor_name                      :string(100)
#  consignor_email                     :string(50)
#  consignor_phone                     :string(20)
#  consignee_name                      :string(100)
#  consignee_email                     :string(50)
#  consignee_phone                     :string(20)
#  volume                              :decimal(12, 3)
#  volume_measure                      :string(10)
#  is_service_provider_created_request :boolean          default(FALSE)
#
# Indexes
#
#  index_requests_on_invoice_number                       (invoice_number)
#  index_requests_on_parent_request_id                    (parent_request_id)
#  index_requests_on_requestable_id_and_requestable_type  (requestable_id,requestable_type)
#  index_requests_on_status_and_consignee_company_id      (status,consignee_company_id)
#  index_requests_on_status_and_consignor_company_id      (status,consignor_company_id)
#  index_requests_on_status_and_requester_id              (status,requester_id)
#

class RequestsController < DesktopController
  before_action :get_request, :only => [:cancel_form, :complete_consignments_creation_form, :cancel, :complete_consignments_creation, :set_distance, :by_email, :send_email, :sh_email_form, :send_email_to_sh,
                                        :sp_sms_form, :send_sms_to_sp, :set_consignment_units, :reprocure,
                                        :edit_contents, :update_contents, :delete_content]
  before_action :only => [:cancel, :cancel_form] {|c| c.authorize_filter(:can_cancel_requests) }
  def cancel_form
    render_facebox_block
  end

  def complete_consignments_creation_form
      render_facebox_block
  end

  def complete_consignments_creation
    respond_to do |format|
       @quote.mark_as_consignments_created!
        flash[:notice] = "Successfully completed consignments for request. #{@quote.number}"
        format.html { redirect_to_referer_or_default(correct_requests_path(@quote)) }
        format.js { js_redirect_to(request.referer || correct_requests_path(@quote)) }
    end
  end

  def cancel
    respond_to do |format|
      if @quote.cancel(params[request_sym_in_params])
        flash[:notice] = "Successfully cancelled request. #{@quote.number}"
        format.html { redirect_to_referer_or_default(correct_requests_path(@quote)) }
        format.js { js_redirect_to(request.referer || correct_requests_path(@quote)) }
      else
        flash[:error] = "Failed to cancel the request."
        format.html { redirect_to_referer_or_default(correct_requests_path(@quote)) }
        format.js { js_redirect_to(request.referer || correct_requests_path(@quote)) }
      end
    end
  end

  def set_distance
    d = params[:distance].to_i
    @quote.update_attribute(:distance, d)
  end

  def by_email
  end

  def send_email
    if SidekiqWorker.is_worker_active?(SendQuoteSummaryMailWorker)
      Rails.logger.info("requests_controller---send_email---SendQuoteSummaryMailWorker---")
      SendQuoteSummaryMailWorker.perform_async(@quote.id, params[:email])
    else
      Rails.logger.info("requests_controller---send_email---delayed-job---")
      @quote.delay.send_quote_summary_mail(@quote, params[:email])
    end
    flash[:success] = "Email sent to #{params[:email]}"
    redirect_to correct_request_responses_path(@quote)
  end

  def sp_sms_form
    #if current_company.show_names && @quote.present?
    if @quote.present?
      @response = @quote.responses.find(params[:sp_response_id])
      @service_provider = @response.service_provider
      @users = @response.find_contact_users
    else
      flash[:error] = "You don't have access to this page."
      redirect_to correct_requests_path(@quote)
    end
  end

  def send_sms_to_sp
    #if current_company.show_names && @quote.present?
    if @quote.present?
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
        if SidekiqWorker.is_worker_active?(SendSmsWorker)
          Rails.logger.info("user---SendSmsWorker---")
        
          SendSmsWorker.perform_async(
            current_user.id,
            message,
            mobile_number,
            false,
            @quote.shipx_customer.try(:sms_sender_id),
            nil,
            content_id
          )
        
          Rails.logger.info("user---send_sms async---")
        else
          current_user.send_later(
            :send_sms,
            message,
            mobile_number,
            false,
            @quote.shipx_customer.try(:sms_sender_id),
            nil,
            content_id
          )
        end        
      end
      flash[:notice] = "SMS sent to #{mobile_numbers.join(', ')}."
      redirect_to correct_request_responses_path(@quote)
    else
      flash[:error] = "You don't have access to this page."
      redirect_to correct_requests_path(@quote)
    end
  end

  def sh_email_form
    if @quote.present?
      @response = @quote.responses.find(params[:sp_response_id])
      @shipper = @quote.requester
      @users = [@shipper.primary_facility.try(:primary_user)].compact
      @email_ids = (@users.map(&:email) + [@quote.additional_email]).select(&:present?).join(", ")
    else
      flash[:error] = "You don't have access to this page."
      redirect_to correct_requests_path(@quote)
    end
  end

  def send_email_to_sh
    if @quote.present?
      @response = @quote.responses.find(params[:sp_response_id])
      recipients = [params[:email_ids]].flatten
      if recipients.present? 
        if SidekiqWorker.is_worker_active?(QuoteResponseMailerWorker)
          Rails.logger.info("requests_controller---send_email_to_sh---QuoteResponseMailerWorker---")
          QuoteResponseMailerWorker.perform_async(@response.id, recipients, params[:link], @current_user.id, request.base_url)
        else
          Rails.logger.info("requests_controller---send_email_to_sh---delayed-job---")
          QuoteMailer.delay.response_send_mail(@response, recipients, [], params[:link], @current_user, request.base_url)
        end
        flash[:success] = "Email sent to shipper #{recipients}."
      else
        flash[:error] = "Mail is not valid."
      end
      redirect_to correct_requests_path(@quote)
    else
      flash[:error] = "You don't have access to this page."
      redirect_to correct_requests_path(@quote)
    end
  end

  def edit_contents
    @consignment_contents = @quote.consignment_contents.select { |s| !s.new_record? }
  end

  def update_contents
    if @quote.update_attributes(params[request_sym_in_params])
      flash[:notice] = "Updated successfully."
      redirect_to pickup_request_path(@quote.id)
    else
      flash[:notice] = "Error in updating."
      @consignment_contents = @quote.consignment_contents.select { |s| !s.new_record? }
      render :action => 'edit_contents'
    end
  end

  def delete_content
    @consignment_content = @quote.consignment_contents.find(params[:consignment_content_id])
    consignment_cont_size = @quote.consignment_contents.count
    respond_to do |format|
      if consignment_cont_size > 1 && @consignment_content.destroy
        format.html { redirect_to correct_edit_contents_request_path(@quote) }
        format.js { js_redirect_to(correct_edit_contents_request_path(@quote))}
      else
        flash[:error] = "Failed to delete consignment content."
        format.html { redirect_to correct_edit_contents_request_path(@quote) }
        format.js { js_redirect_to(correct_edit_contents_request_path(@quote))}
      end
    end
  end

  def set_consignment_units
    if @quote.present? && params[:consignment_content_id].present? && params[:value].present?
      @consignment_content = @quote.consignment_contents.find(params[:consignment_content_id])
      if @consignment_content.present?
        @consignment_content.update_attribute(:units, params[:value])
      end
      render :text => @consignment_content.send(:units).to_s
    end
  end

  def close_popup
  end

# Unused methods -- commenting on Mar/31/2022 -- Should remove
#  def auto_complete_for_request_destination_input
#    consignee_company_id = params[:consignee_company_id]
#    cities    =  consignee_company_id.blank? ? City.find_like(params[request_sym_in_params][:destination_input], current_company.country_codes) : []
#    addresses =  current_company.find_ship_to_facilities_like(params[request_sym_in_params][:destination_input])
#    @suggested_addresses_and_cities = addresses + cities
#    render :partial => '/requests/suggested_cities'
#  end
#
#  def auto_complete_for_request_origin_input
#    consignor_company_id = params[:consignor_company_id]
#    cities = consignor_company_id.blank? ? City.find_like(params[request_sym_in_params][:origin_input], current_company.country_codes) : []
#    addresses =  current_company.find_ship_from_facilities_like(params[request_sym_in_params][:origin_input])
#    @suggested_addresses_and_cities = addresses + cities
#    render :partial => '/requests/suggested_cities'
#  end

  def auto_complete_for_request_pickup_area
    render :partial => '/requests/suggested_pincodes', :object => PinCode.find_like(params[request_sym_in_params][:pickup_area], current_company.country_codes, state(params[:origin_input]))
  end

  def auto_complete_for_request_delivery_area
    render :partial => '/requests/suggested_pincodes', :object => PinCode.find_like(params[request_sym_in_params][:delivery_area], current_company.country_codes, state(params[:destination_input]))
  end

  def auto_complete_for_request_consignor_company_name
    company_name = params[request_sym_in_params][:consignor_company_name]
    if company_name.present? && company_name.length > 2
      @suggested_facilities = current_company.find_customer_facilities_like(company_name, nil, SHIP_FROM, INCLUDE_SELF)
      render :partial => '/consignments/suggested_facilities'
    else
      render :nothing => true, :status => 200
    end
  end

  def auto_complete_for_request_consignee_company_name
    company_name = params[request_sym_in_params][:consignee_company_name]
    if company_name.present? && company_name.length > 2
      @suggested_facilities = current_company.find_customer_facilities_like(company_name, nil, SHIP_TO, INCLUDE_SELF)
      render :partial => '/consignments/suggested_facilities'
    else
      render :nothing => true, :status => 200
    end
  end

  def auto_complete_for_consignment_content_description
   if params[:consignment_content][:description].present? && params[:consignment_content][:description].length > 3
      description          = params[:consignment_content][:description]
      consignor_company_id = params[:consignor_company_id]
      consignee_company_id = params[:consignee_company_id]
      consignor_company    = Company.find_by_id(consignor_company_id) 
      consignee_company    = Company.find_by_id(consignee_company_id) 
      companies = [consignor_company, consignee_company, current_company].compact.uniq
      @suggested_products = Product.find_products_like(companies, description)
      render :partial => '/consignments/suggested_products'
    else
      render :nothing => true, :status => 200
    end
  end


  def search
    @quotes = do_search.select { |q| !q.is_booked }.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    render :action => index_action
  end

  def reprocure
    if @quote.editable?(current_company_id) && @quote.is_booked
      flash[:notice] = "This request is already booked. You can't reprocure for it"
    elsif !@quote.can_be_reprocured?
      flash[:notice] = "This request can't be reprocured."
    else
      flash[:notice] = "Your reprocure job is submitted, please come back in a few minutes."
      @quote.reinitialize_responses_offline
    end
    redirect_to @quote.quote? ? correct_requests_path(@quote) : requestable_path(@quote)
  end

  protected

  def get_request(req_id = params[:id])
    @quote = current_user.find_request(req_id) if req_id
    if @quote.present?
      @quote.current_user = current_user
    else
      flash[:error] = "Sorry, no such request was found."
      redirect_to_referer_or_default(correct_bookings_requests_path(Quote.new))
    end
  end

  def request_sym_in_params
    :request
  end

  def index_action 
    :index
  end

  def give_mobile_numbers(params_hash, additional_mobile_numbers, country_code=nil)
    mobile_numbers = params_hash.present? ? params_hash.to_h.find_all{ |e| e[1] == "on"}.collect{ |e| e[0]} : []
    mobile_numbers = mobile_numbers.map{|number| TranstechHelper.normalize_phone(number).to_i}
    if additional_mobile_numbers.present?
      mobile_numbers += additional_mobile_numbers.split(',').map { |number| TranstechHelper.normalize_phone(number, false, country_code).to_i}
    end
    mobile_numbers.select(&:present?).compact.uniq
  end

  def do_search
    if shipper?
      do_search_requester
    else
      do_search_service_provider
    end
  end

  def init_search 
    @display_query = params[:q]
    @referer = params[:referer]
    @search_result = true
  end

  def do_search_requester
    init_search
    query = "(sender:#{current_company.id} OR recipient:#{current_company.id}) #{params[:q]}"
    exec_query(query)
  end

  def do_search_service_provider
    init_search
    query = "(mediator:#{current_company.id} OR service_provider:#{current_company.id}) #{params[:q]}"
    exec_query(query)
  end

  def exec_query(query)
    quotes=[]
    if params[:q] =~ /^R(\d+)/i
      r_id = params[:q].slice(1..-1).to_i
      quotes = Request.where(id: r_id).all
    else
      ref_number = params[:q]
      number = params[:q]
      quotes = Request.where('invoice_number LIKE ? OR number LIKE ?','%'+ref_number.to_s+'%','%'+number.to_s+'%')
    end
    if quotes.nil?
      model = request_sym_in_params.to_s.camelize
      search = ActsAsXapian::Search.new([model.constantize], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      quotes = search.results.collect { |result| result[:model] }
    end
    quotes = quotes.present? ? quotes : []
    quotes.reject { |q| q.nil? }.sort { |x, y| y.created_at <=> x.created_at }
  end

  def requestable_path(quote)
    path = ''
    if quote.procurement_request?
      requestable = quote.requestable
      if requestable.is_a?(Manifest)
        path = manifest_path(requestable)
      elsif requestable.is_a?(Lr)
        path = consignment_path(requestable)
      end
    end
    path = correct_request_responses_path(quote) if path.blank?
    path
  end

  def give_emails(params_hash)
    params_hash.present? ? params_hash.to_h.find_all{ |e| e[1] == "on"}.collect{ |e| e[0]}.join(', ') : ""
  end

end

