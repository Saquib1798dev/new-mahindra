class Integration::StatusController < Integration::IntegrationsController
  before_filter :authenticate_api_tt_user
  before_filter :only => [:index] {|c| c.api_authorize_filter(:execute_status_view_apis) }

  def index
    q = params[:q]
    case
    when q.is_a?(Array)
      checks_needed = q
    when q.is_a?(String) && q.include?(',')
      checks_needed = q.split(',')
    when q.is_a?(String) && !q.include?(',') 
      checks_needed = [q]
    else
      checks_needed = nil
    end
    status = ShipxStatus.check(checks_needed)

    respond_to do |format|
      format.xml {render xml: status.to_xml({root: :status})}
      format.json {render json: status.to_json }
    end
  end

end
