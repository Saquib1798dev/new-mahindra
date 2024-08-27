class Partners::RelationshipsController < DesktopController
  # Uncomment this after adding user level security.
  #before_filter :management_login_required 
  before_filter :set_partner_type
  before_filter :set_current_company
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_partners

  protected
  def set_current_company
    @current_company = current_company
  end

  def set_partner_type
    @partner_type = case
                    when vendor_view? then VENDOR
                    when hub_view?    then HUB_COMPANY
                    else CUSTOMER
                    end
    set_customer_type if customer? && current_company_is_a_service_provider?
  end

  def set_customer_type
    if customer?
      @customer_type = (params[:type].present? && params[:type] == SECONDARY) ? SECONDARY : PRIMARY
    end
  end

  def primary_customer?
    @customer_type == PRIMARY ? true : false
  end
  helper_method :primary_customer?

  def secondary_customer?
    !primary_customer?
  end
  helper_method :secondary_customer?

  def set_partner
    # @partner = @current_company.customers.find_by_id(params[:partner_id]) || @current_company.vendors.find_by_id(params[:partner_id]) unless params[:partner_id].blank?
    # TODO hack, should be able to edit consumer address as well..
    unless params[:partner_id].blank?
      disallow_if_partner_is_shipx_primary_customer(params[:partner_id])
=begin
      if shipper?
        @partner = @current_company.find_shippers_company(params[:partner_id]) || @current_company.find_shippers_transporter(params[:partner_id])
      else
        @partner = @current_company.customers.find_by_id(params[:partner_id]) || @current_company.vendors.find_by_id(params[:partner_id])
      end
=end
      @partner = @current_company.customers.find_by_id(params[:partner_id]) || @current_company.vendors.find_by_id(params[:partner_id])
      @partner = @current_company.hub_companies.find_by_id(params[:partner_id]) if @partner.blank? && current_company.shipx_customer?
      if @partner.blank?
        consumer = Company.consumer_company
        @partner = consumer if consumer.present? && consumer.id == params[:partner_id].to_i
      end
    end
  end

  def set_facility
    @facility = @partner.facilities.find(params[:facility_id]) unless params[:facility_id].blank?
  end

  def set_user
    @user = @facility.find(params[:user_id]) unless params[:user_id].blank?
  end

  def set_second_level_menu_to_partners
    @show_second_level_menu = true
    @selected_nav_link = vendor_view? ? "vendors" : "customers"
  end

end
