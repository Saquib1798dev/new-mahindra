class Integration::RfpHeadersController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  #ssl_required :create
  before_filter :only => [:create, :update] {|c| c.api_authorize_filter(:execute_rfp_header_manage_apis) }

  def create
    service_option_id = ServiceOption.list.find { |opt| opt.first.downcase.eql?(params[:rfp_header][:service_option].to_s.strip.downcase) }.try(:last)
    @rfp_header = ProposalRequestHeader.new(params[:rfp_header].
                                            except(:service_option).
                                            merge({service_option_id: service_option_id,
                                                    requester_id: current_user.employed_by_id}))

    if @rfp_header.save
      respond_to do |format|
        format.xml { render xml: @rfp_header.to_xml(only: [:id, :reference], root: 'rfp_header') }
        format.json { render json: @rfp_header.as_json(only: [:id, :reference], root: 'rfp_header') }
      end
    else
      respond_to do |format|
        format.xml { render xml: @rfp_header.errors.full_messages.to_xml(root: 'errors'), status: 422 }
        format.json { render json: @rfp_header.errors.full_messages.as_json, status: 422 }
      end
    end
  end

  def update
    @rfp_header = ProposalRequestHeader.find_by_reference(params[:id]) ||
      ProposalRequestHeader.find_by_id(params[:id])
    raise ActiveRecord::RecordNotFound, "RFP not found" if @rfp_header.blank?

    @rfp_header.mark_closed_offline if params[:rfp_header].present? && params[:rfp_header][:closed]
    if @rfp_header.update_attributes(params[:rfp_header].except(:closed))
      respond_to do |format|
        format.xml { render nothing: true, status: 200 }
        format.json { render nothing: true, status: 200 }
      end
    else
      respond_to do |format|
        format.xml { render xml: @rfp_header.errors.full_messages.to_xml(root: 'errors'), status: 422 }
        format.json { render json: @rfp_header.errors.full_messages.as_json, status: 422 }
      end
    end
  end
end
