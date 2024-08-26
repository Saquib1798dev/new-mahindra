class ShipperProcurementsController < DesktopController
  before_action :shipper_login_required
  before_action :get_procurement_request, :only   => [:show, :edit, :update, :consignments]

  # filter_access_to :all

  def index
    @procurement_requests = current_user.dashboard_procurement_requests(params[:page])
  end

  def consignments
    @consignments = @procurement_request.consignments
    if @consignments.blank?
      flash[:error] = "No consignments found"
      redirect_to shipper_procurements_path
    end
  end

  def get_procurement_request
    @procurement_request = current_user.find_procurement_request(params[:id])
    if @procurement_request.blank?
      flash[:error] = "No such procurement found"
      redirect_to shipper_procurements_path
    end
  end
end
