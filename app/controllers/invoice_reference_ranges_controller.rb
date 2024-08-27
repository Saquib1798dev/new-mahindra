class InvoiceReferenceRangesController < DesktopController
  before_filter :management_or_manage_permission
  before_filter :service_provider_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_service_provider
  before_filter :facility_or_service_provider

  def index    
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    if @service_provider.present?
      @invoice_reference_ranges = get_invoice_reference_range(@service_provider, params[:id], params[:type], disabled)
    elsif  @facility.present?
      @invoice_reference_ranges = get_invoice_reference_range(@facility, params[:id], params[:type], disabled)
    end
  end

  def new
    if @service_provider.present?
      @invoice_reference_range = @service_provider.invoice_reference_ranges.build
    elsif @facility.present?
      @invoice_reference_range = @facility.invoice_reference_ranges.build
    end    
  end

  def create
    if @service_provider.present?
      if params[:type] == "invoice_range"
        @invoice_reference_range = @service_provider.invoice_reference_ranges.build(params[:numeric_range]) 
      elsif params[:type] == "invoice_ref_range"
        @invoice_reference_range = @service_provider.vendor_invoice_reference_ranges.build(params[:numeric_range]) 
      end      
    else @facility.present?
      params[:numeric_range][:company_id] = current_company.id
      if params[:type] == "invoice_range"
        @invoice_reference_range = @facility.invoice_reference_ranges.build(params[:numeric_range])
      elsif params[:type] == "invoice_ref_range"
        @invoice_reference_range = @facility.vendor_invoice_reference_ranges.build(params[:numeric_range])
      end
    end
    if @invoice_reference_range.save
      flash[:notice] = "Range successfully created"
      redirect_to default_path((@service_provider || @facility), @invoice_reference_range.is_disabled)
    else
      render :new
    end                                                                                                                                            
  end

  def edit
    get_invoice_reference_ranges()
    unless @invoice_reference_range
      flash[:error] = 'No such range found'
      redirect_to default_path((@service_provider || @facility), @invoice_reference_range.try(:is_disabled))
    end
  end
  
  def update
    get_invoice_reference_ranges()
    if @invoice_reference_range.update_attributes(params[:numeric_range])
      flash[:notice] = 'Range updated successfully'
      redirect_to default_path(@service_provider || @facility, @invoice_reference_range.is_disabled)
    else
      render :edit
    end
  end

  def disable_or_enable
    get_invoice_reference_ranges()
    if @invoice_reference_range.update_attributes!(is_disabled: !@invoice_reference_range.is_disabled)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path((@service_provider || @facility), !@invoice_reference_range.is_disabled)
  end

  def destroy
    get_invoice_reference_ranges()
    if @invoice_reference_range.destroy
      flash[:notice] = 'Range deleted successfully'
      redirect_to default_path((@service_provider || @facility), @invoice_reference_range.is_disabled)
    else
      render :edit
    end
  end
  
  private

  def get_invoice_reference_ranges()
    if @service_provider.present?
      @invoice_reference_range = get_invoice_reference_range(@service_provider, params[:id], params[:type])
    else
      @invoice_reference_range = get_invoice_reference_range(@facility, params[:id], params[:type])
    end
  end

  def facility_or_service_provider
    if params[:service_provider_id].present?
      @service_provider = get_service_provider(params[:service_provider_id]) || return
    elsif params[:facility_id].present?
      @facility = get_facility(params[:facility_id]) || return
    end
  end
  
  def get_service_provider(sp_id)
    if current_company.id == sp_id.to_i && current_company.is_a?(ServiceProvider)
      current_company
    else
      flash[:error] = 'No such company found'
      redirect_to default_path(current_company || @facility)
      nil
    end
  end

  def get_facility(facility_id)
    if Facility.find(facility_id)
      Facility.find(facility_id)
    else
      flash[:error] = 'No such facility found'
      redirect_to default_path(current_company || @facility)
      nil
    end
  end

  def get_invoice_reference_range(company, id= nil, type=nil, disabled= nil)
    invoice_reference_ranges = type == "invoice_range" ? company.invoice_reference_ranges : company.vendor_invoice_reference_ranges if company 
    return invoice_reference_ranges.find_by_id(id) if company && id.present?
    if invoice_reference_ranges.present? 
      if  @service_provider.present?
        disabled.nil? ? invoice_reference_ranges : invoice_reference_ranges.where(is_disabled: disabled,facility_id: nil)    
      else
        disabled.nil? ? invoice_reference_ranges : invoice_reference_ranges.where(is_disabled: disabled)
      end
    end    
  end

  def default_path(service_provider, disabled = false)
    if @service_provider.present? && params[:type].present?
      !disabled ? service_provider_invoice_reference_ranges_path(service_provider_id: @service_provider&.id, type: params[:type]) :
                        service_provider_invoice_reference_ranges_path(service_provider_id: @service_provider&.id, disabled: disabled , type: params[:type])
    elsif @service_provider.present?
      service_provider_path(service_provider)
    else
      facility_path(service_provider)
    end
  end

  def set_second_level_menu_to_service_provider
    @show_second_level_menu = true
    @selected_nav_link = "service_provider"
  end

end
