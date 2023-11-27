class Admin::ShipxCustomersController < DesktopController
  before_filter :admin_login_required
  before_filter :set_menu_to_settings

  def index
    @companies = ShipxCustomer.shipx_customers
  end

  def create
    @company = Company.find(params[:company_id])
    if @company.present? && ShipxCustomer.create!(:company_id => params[:company_id])
      flash[:notice] = "Added to shipX Customer List"
    else
      flash[:error] = "Could not added from shipX Customer List"
    end
    redirect_to request.referer
  end

  def destroy
    @shipx_customer = ShipxCustomer.find_by_company_id(params[:id])
    if @shipx_customer.present? && @shipx_customer.destroy
      flash[:notice] = "Removed from shipX Customer List"
    else
      flash[:error] = "Could not remove from shipX Customer List"
    end
    redirect_to request.referer
  end


end
