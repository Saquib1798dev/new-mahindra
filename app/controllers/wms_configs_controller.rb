class WmsConfigsController < DesktopController
  before_action :management_or_manage_permission
  before_action :get_facility_and_partner
  
  def index
  end
    

  def get_facility_and_partner
    @facility = Facility.find_by_id(params[:facility_id])
    if @facility.present? && (current_company.id == @facility.company_id || current_company.primary_customer?(@facility.company_id))
      if current_company.id == @facility.company_id
        @is_self = true
      else
        @partner = @facility.company
        @is_self = false
      end
      render layout: "application_react"
    else
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(partners_path(:partner => CUSTOMER, :type => PRIMARY))
    end
  end
end 
