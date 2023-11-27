class ServiceOrdersController < DesktopController

  before_filter :can_manage_supplementary_service_orders_for_company, only: [:index]
  before_filter :only => [:show, :index, :print] {|c| c.authorize_filter(:view_supplementary_service_orders) }
  before_filter :only => [:new] {|c| c.authorize_filter(:manage_supplementary_service_orders) }


  def index
     render layout: "application_react"
  end

  def show
    @id = params[:id]
    # Not checking if this id exist or not if a user has access to this id. This must be checked by uiapi show
    render layout: "application_react"
  end

  def new
    @provided_for_type = params[:provided_for_type]
    @provided_for_id = params[:provided_for_id]
    case @provided_for_type
    when 'TransportOrder', 'Lr', 'Challan'
      @provided_for_type = 'TransportOrder'
      @service_category_name = 'Transportation Supplementary'
    when 'Request', 'Quote'
      @provided_for_type = 'Request'
      @service_category_name = 'Transportation Supplementary'
    when 'Manifest'
      @provided_for_type = 'Manifest'
      @service_category_name = 'Transportation Supplementary'
    when 'Vehicle'
      @service_category_name = 'Vehicle Supplementary'
    else 
      @service_category_name = 'Generic Supplementary'
    end
    if @service_category_name == 'Transportation Supplementary' && current_company.is_a?(ServiceProvider) && !current_company.shipx_customer?
      #vendors cannot create a transportation SO against Transport orders. ( as per tkt 11521)
      flash[:notice] = 'Sorry, you do not have permission to create a Tranportation Service Order.'
      redirect_to_referer_or_default(dashboard_path)
    else
      render layout: "application_react"
    end
  end

  def print
    @so = SupplementaryServiceOrder.find_by_id(params[:id])
    if @so.blank?
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(dashboard_path)
    else
      @so.generate_bar_code
      print_template_name = @so.service_order_print_template(current_company)
      render_print(print_template_name, @so.print_xml, [@so.service_provider_id].compact)
    end
  end

  private 

  def can_manage_supplementary_service_orders_for_company
  	@company = Company.find_by_id(params[:company_id]) if params[:company_id].present?
  	@company = current_company if @company.blank?
  	
  	if @company.present?
      
      if !(current_company.id == @company.id || current_company.primary_customer?(@company.id) || current_company.vendor?(@company.id))
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(dashboard_path)
      else
      	@is_shipx_customer = @company.shipx_customer?
      	@is_service_provider = @company.is_a?(ServiceProvider)
        @is_shipper = @company.is_a?(Shipper)
      end
  	end
    
  end
end
