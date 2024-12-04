class SupplementaryServicesController < DesktopController
  
  before_action :management_or_manage_permission, only: [:manage, :subscribed_charges]
  before_action :initialize_flags


  def manage
    _company = Company.find_by_id(params[:company_id]) if params[:company_id].present?
    if _company.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(dashboard_path) and return
    end
    if _company.is_a?(ServiceProvider)
      get_service_provider_or_partner
    elsif _company.is_a?(Shipper)
      get_shipper_or_partner
    else
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(dashboard_path) and return
    end
    @display_name = @vendor || @customer ? @partner.try(:name) : current_company&.name
    render layout: "application_react"
  end

  def subscribed_charges
    #not checking any filters here..assuming that subscribed charges controller is doing that
    @selected_service_id = params[:service].to_i
    @service_type = params[:service_type]
    @selected_service_name = ProvidedService.find_by_id(@selected_service_id)&.name
    @company_id = current_company.id
    render layout: "application_react"
  end

  private 

  def initialize_flags
    @vendor = false
    @customer = false
    @shipx_customer = current_company.shipx_customer?
  end

  def get_service_provider
    @service_provider = current_user.employed_by
  end

  def get_service_provider_or_partner
    if params[:company_id] != current_company.id.to_s
      @service_provider = current_company.vendors.find_by_id(params[:company_id])
      if @service_provider.blank?
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(partners_path(:partner => VENDOR))
      else
        @partner = @service_provider
        @vendor = true
      end
    else
      get_service_provider
      @vendor = false
    end
  end
  def get_shipper
    @shipper = current_user.employed_by if shipper?
    if @shipper.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(dashboard_path) and return
    end
  end

  def get_shipper_or_partner
    @shipper = current_company.customers.find_by_id(params[:company_id])
    if @shipper.present?
      @partner = @shipper
      @customer = true
    elsif @shipper.blank? && params[:company_id] != current_company.id.to_s
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(partners_path(:partner => CUSTOMER)) and return
    else
      get_shipper
      @customer = false
    end
    @is_primary_customer = current_company.primary_customers.where(id: @shipper.try(:id)).present?
  end
end

