class Integration::RfpResponsesController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  #ssl_required :create
  before_filter :only => [:update] {|c| c.api_authorize_filter(:execute_rfp_response_manage_apis) }
  before_filter :only => [:index] {|c| c.api_authorize_filter([:execute_rfp_response_view_apis, :execute_rfp_response_manage_apis]) }


  def index
    @rfp_header = ProposalRequestHeader.find_by_reference(params[:rfp_header_id]) ||
      ProposalRequestHeader.find_by_id(params[:rfp_header_id])
    raise ActiveRecord::RecordNotFound, "RFP not found" if @rfp_header.blank?

    service_option = ServiceOption.list.find { |opt| opt.last.eql?(@rfp_header.service_option_id) }.try(:first)
    service_option_proc = Proc.new { |options| options[:builder].tag!('service-option', service_option) }

    responses_xml = @rfp_header.to_xml(root: 'rfp_header',
                                       only: [:id, :reference, :starts_at, :ends_at, :due_at, :notes, :special_instructions],
                                       :procs => [ service_option_proc ]) { |rfp_header_xml|
      @rfp_header.proposal_requests.each { |request|
        request_procs = Array.new.tap do |a|
          a.push Proc.new { |options, req| options[:builder].tag!('truck-category',
                                                        @rfp_header.requester.truck_category_list.find { |opt| opt.last.eql?(req.truck_category_id) }.try(:first)) }
          a.push Proc.new { |options, req| options[:builder].tag!('origin-area', req.pickup_area) }
          a.push Proc.new { |options, req| options[:builder].tag!('origin-city', req.o_city.try(:name)) }
          a.push Proc.new { |options, req| options[:builder].tag!('origin-state', req.o_city.try(:state)) }
          a.push Proc.new { |options, req| options[:builder].tag!('destination-area', req.delivery_area) }
          a.push Proc.new { |options, req| options[:builder].tag!('destination-city', req.d_city.try(:name)) }
          a.push Proc.new { |options, req| options[:builder].tag!('destination-state', req.d_city.try(:state)) }
        end
        request.to_xml(builder: rfp_header_xml,
                   root: 'lane',
                   only: [:id, :status, :is_full_load, :number_of_trucks_required, :weight, :weight_measure, :volumetric_weight, :consignment_value, :target_price],
                   procs: request_procs,
                   skip_instruct: true) { |request_xml|
          response_procs = Array.new.tap do |a|
            a.push Proc.new { |options, res| options[:builder].tag!('service-provider', res.service_provider.name) }
            a.push Proc.new { |options, res|
              if res.status.eql?(Response::INITIALIZED)
                options[:builder].tag!('status', 'not responded')
              else
                options[:builder].tag!('status', res.status)
                options[:builder].tag!('status', res.is_booked)
                options[:builder].tag!('status', res.is_full_load_response)
                options[:builder].tag!('status', res.number_of_trucks_suggested)
                options[:builder].tag!('truck-category', res.type_of_truck)
                options[:builder].tag!('unit-charge', res.charge_line_items.find_by_description("freight_charge").try(:unit_charge).to_f)
                options[:builder].tag!('unit-measure', res.charge_line_items.find_by_description("freight_charge").try(:unit_measure))
                options[:builder].tag!('free-detention-time', res.free_detention_time)
                options[:builder].tag!('detention-charge', res.detention_charge)
                options[:builder].tag!('transit-time', res.transit_time)
                options[:builder].tag!('expires-at', res.expires_at)
                options[:builder].tag!('additional-notes', res.additional_notes)
                options[:builder].tag!('total', res.total)
              end
            }
          end
          request.responses.to_xml(builder: request_xml,
                                   root: 'responses',
                                   only: [:id], # 'only' cannot be omitted or be empty
                                   procs: response_procs,
                                   skip_instruct: true)
          request.consignment_contents.to_xml(builder: request_xml,
                                   root: 'consignment-contents',
                                   only: [:id, :description, :units, :unit_type],
                                   skip_instruct: true)
        }
      }
    }

    respond_to do |format|
      format.xml { render xml: responses_xml }
      format.json { render json: @rfp_header.proposal_requests.to_xml(only: [:id], root: 'lanes') }
    end
  end

  def update
    @rfp_header = ProposalRequestHeader.find_by_reference(params[:rfp_header_id]) ||
      ProposalRequestHeader.find_by_id(params[:rfp_header_id])
    raise ActiveRecord::RecordNotFound, "RFP not found" if @rfp_header.blank?

    @response = @rfp_header.proposal_responses.find(params[:id])
    raise ActiveRecord::RecordNotFound, "RFP Response not found" if @response.blank?

    if @response.update_attributes(params[:response])
      respond_to do |format|
        format.xml { render nothing: true, status: 200 }
        format.json { render nothing: true, status: 200 }
      end
    else
      respond_to do |format|
        format.xml { render xml: @response.errors.full_messages.to_xml(root: 'errors'), status: 422 }
        format.json { render json: @response.errors.full_messages.as_json, status: 422 }
      end
    end
  end
end
