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

class ProposalRequestsController < RequestsController
  #filter_access_to :all Need to add security stuff! 
  before_action :set_menu_to_proposals
  before_action :get_request, :only => [:show, :edit, :update, :done, :by_email, :sp_sms_form, :destroy, :send_requests]

  def index 
    redirect_to :action=> index_action
  end

  def initiated_requests
    @quotes = current_user.dashboard_initiated_proposal_requests(params[:page])
  end

  def respondable_requests
    @dashboard_quotes, @rejected_quotes, @responses = current_user.dashboard_respondable_proposal_requests(params[:page])
    @dashboard_quotes = @dashboard_quotes.paginate :page => params[:page]
    @rejected_quotes = @rejected_quotes.paginate :page => params[:page]
  end

  def new
    @quote  = ProposalRequest.new(:is_full_load => false, :enroute_location_type => Lane::NO_ENROUTE_LOCATION, :requester_id => current_company_id )
    @quote.consignment_contents.build
  end

  def create
    build_request
    if @quote.save
      redirect_to correct_requests_path(@quote)
    else
      render :action => "new"
    end
  end

  def show 
    @messages  = @quote.all_message_details_for(current_company)
  end

  def edit
    render_facebox_block
  end

  def update
    if @quote.update_attributes(params[:quote])
      flash[:notice] = "Updated successfully."
    else
      flash[:notice] = "Error in updating."
    end
    redirect_to request_referer('proposal_requests', 'update') || correct_request_path(@quote)
  end

  def done 
    if @quote.close_booking
      flash[:notice] = "Updated successfully."
    else 
      flash[:notice] = "Error in updating."
    end
    redirect_to correct_requests_path(@quote)
  end

  def search_respondable
    @dasboard_quotes = do_search.select { |q| !q.is_booked }.paginate
    render :action=>:respondable_requests
  end

  def bookings 
    redirect_to :action => :initiated_bookings
  end

  def initiated_bookings 
    @quotes = current_user.dashboard_initiated_proposal_requests(params[:page], is_booked=true)
  end

  def initiated_bookings_search
    @quotes = do_search_requester.select { |q| q.is_booked && q.is_a?(ProposalRequest) } 
    @quotes = @quotes.paginate :page => params[:page], :order => 'id DESC'
    render :action=>:initiated_bookings
  end

  def destroy
    if @quote.proposal_responses.where(status: Response::RESPONDED).count.zero?
      @quote.delete
      flash[:notice] = "Lane deleted"
    else
      flash[:notice] = "Lane has responses - cannot be deleted"
    end
    redirect_to lanes_rfp_header_path(@quote.proposal_request_header_id)
  end

  def send_requests
    @quote.responses.where("responses.status" => Response::UNDER_REVIEW).each { |response|
      response.update_attribute(:status, Response::INITIALIZED)
    }
    flash[:notice] = "Requests sent to all service providers in this lane"
    redirect_to lanes_rfp_header_path(@quote.proposal_request_header_id)
  end

  protected

  def request_sym_in_params
    :proposal_request
  end

  def index_action
    if shipper? || mediator_for_atleast_one_company?
      :initiated_requests
    else 
      :respondable_requests
    end
  end

  def build_request
    @quote = ProposalRequest.new(params[request_sym_in_params])
    @quote.requester_id = current_company_id
    @quote.current_user = current_user
  end

end
