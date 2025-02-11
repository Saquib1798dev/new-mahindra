class Integration::ShipxCustomersController < Integration::IntegrationsController
  #ssl_required  :create
  before_action :authenticate_api_user

  def list
    companies = current_company.vendors.where("exists (select '1' from shipx_customers where company_id = companies.id)").all
    shippers  = companies.map{|v| v.primary_customers.include?(current_company) ? [current_company] : v.primary_customers & current_company.vendors }.flatten.compact.uniq.map{|c| {id: c.id, name: c.name, type: c.type, can_schedule_appointment: c.can_schedule_appointment, logo: logo_image_url(c)}}
    companies = companies.map{|v| {id: v.id, name: v.name, type: v.type, shippers: shippers}}
    companies << {current_company: {id: current_company.id, name: current_company.name, type: current_company.type, can_schedule_appointment: current_company.can_schedule_appointment}}
    if companies.present?
      respond_to do |format|
        format.xml  { render xml: companies.to_xml(root: :companies) }
        format.json { render json: companies.as_json(root: :companies) }
      end
    else
      raise ActiveRecord::RecordNotFound, "Unable to fetch Customers list"
    end
  end

  private

  def logo_image_url(company)
    image_uri = company.logo.try(:url)
    URI.join(request.url, image_uri)&.to_s if image_uri.present?
  end
    
end
