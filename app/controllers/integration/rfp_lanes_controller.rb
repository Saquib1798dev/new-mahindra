class Integration::RfpLanesController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  #ssl_required :create
  before_filter :only => [:create] {|c| c.api_authorize_filter(:execute_rfp_lanes_manage_apis) }

  def create
    @rfp_header = ProposalRequestHeader.find_by_reference(params[:rfp_header_id].to_s.strip) ||
      ProposalRequestHeader.find_by_id(params[:rfp_header_id].to_i)
    raise ActiveRecord::RecordNotFound, "RFP not found" if @rfp_header.blank?

    @service_providers = @rfp_header.requester.vendors.where(name: params[:rfp_header][:service_providers].map { |sp| sp[:name].to_s.strip } || [])
    @lanes = []
    params[:rfp_header][:lanes].each do |lane_params|
      o_city = City.find_by_name_and_state(lane_params[:origin_city].to_s.strip, State.get_state_name(lane_params[:origin_state]))
      d_city = City.find_by_name_and_state(lane_params[:destination_city].to_s.strip, State.get_state_name(lane_params[:destination_state]))
      raise ActiveRecord::RecordNotFound, "City, State #{lane_params[:origin_city]}, #{lane_params[:origin_state]} not found" if o_city.blank?
      raise ActiveRecord::RecordNotFound, "City, State #{lane_params[:destination_city]}, #{lane_params[:destination_state]} not found" if d_city.blank?

      truck_category_id = current_user.employed_by.truck_category_list.find { |opt| opt.first.downcase.eql?(lane_params[:truck_category].to_s.strip.downcase) }.try(:last)
      service_option_id = lane_params[:service_option].present? ? ServiceOption.list.find { |opt| opt.first.downcase.eql?(lane_params[:service_option].to_s.strip.downcase) }.try(:last) : nil
      lane = @rfp_header.proposal_requests.build(o_city_id: o_city.id,
                                                 d_city_id: d_city.id,
                                                 pickup_area: lane_params[:origin_area],
                                                 delivery_area: lane_params[:destination_area],
                                                 origin_input: [lane_params[:origin_area], o_city.print_name].reject(&:blank?).join(', '),
                                                 destination_input: [lane_params[:destination_area], d_city.print_name].reject(&:blank?).join(', '),
                                                 is_full_load: lane_params[:is_full_load],
                                                 is_roundtrip: lane_params[:is_roundtrip],
                                                 weight: lane_params[:weight],
                                                 weight_measure: lane_params[:weight_measure],
                                                 consignment_value: lane_params[:consignment_value],
                                                 truck_category_id: truck_category_id,
                                                 number_of_trucks_required: lane_params[:number_of_trucks_required] || 1,
                                                 target_price: lane_params[:target_price],
                                                 response_uom: lane_params[:response_uom],
                                                 requester_id: @rfp_header.requester_id,
                                                 service_option_id: service_option_id.present? ? service_option_id : @rfp_header.service_option_id,
                                                 consignment_contents_attributes: { "0" => lane_params[:consignment_contents].merge({units: 1}) })
      lane.current_user = current_user
      lane.ready_for_pickup_at = @rfp_header.starts_at
      @lanes << lane
    end

    if @rfp_header.save
      # remove lanes which have no responses
      @rfp_header.proposal_requests.where("id NOT IN (?)", @lanes.map(&:id)).
        select { |req| req.proposal_responses.where(status: Response::RESPONDED).count.zero? }.
        each { |req| req.destroy }

      # add service providers asked for to all lanes
      response_count = @lanes.size*@service_providers.size

      if response_count <= ProposalRequestHeader::RFP_RESPONSE_PERFORMANCE_LIMIT
        @lanes.each { |lane|
          @service_providers.each { |service_provider|
            lane.add_service_provider!(service_provider, nil)
          }
        }
      else
        @lanes.map{|lane| @rfp_header.add_service_providers_offline!(lane, @service_providers.map(&:id))}
      end

      respond_to do |format|
        format.xml { render xml: @rfp_header.proposal_requests.to_xml(only: [:id], root: 'lanes') }
        format.json { render json: @rfp_header.proposal_requests.to_xml(only: [:id], root: 'lanes') }
      end
    else
      respond_to do |format|
        format.xml { render xml: @rfp_header.errors.full_messages.to_xml(root: 'errors'), status: 422 }
        format.json { render json: @rfp_header.errors.full_messages.as_json, status: 422 }
      end
    end
  end
end
