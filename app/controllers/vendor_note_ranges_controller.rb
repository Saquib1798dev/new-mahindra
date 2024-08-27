class VendorNoteRangesController < DesktopController
  before_filter :management_or_manage_permission
  before_filter :service_provider_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_service_provider
  before_filter :facility_or_service_provider

  def index    
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    if @service_provider.present?
      @vendor_note_ranges = get_vendor_note_range(@service_provider, params[:id], params[:type], disabled)
    elsif  @facility.present?
      @vendor_note_ranges = get_vendor_note_range(@facility, params[:id], params[:type], disabled)
    end
  end

  def new
    if @service_provider.present?
      @vendor_note_range = @service_provider.vendor_note_ranges.build
    elsif @facility.present?
      @vendor_note_range = @facility.vendor_note_ranges.build
    end    
  end

  def create
    if @service_provider.present?
        @vendor_note_range = @service_provider.vendor_note_ranges.build(params[:numeric_range]) 
    else @facility.present?
      params[:numeric_range][:company_id] = current_company.id
        @vendor_note_range = @facility.vendor_note_ranges.build(params[:numeric_range])
    end
    if @vendor_note_range.save
      flash[:notice] = "Range successfully created"
      redirect_to default_path((@service_provider || @facility), @vendor_note_range.is_disabled)
    else
      render :new
    end                                                                                                                                            
  end

  def edit
    get_vendor_note_ranges()
    unless @vendor_note_range
      flash[:error] = 'No such range found'
      redirect_to default_path((@service_provider || @facility) )
    end
  end
  
  def update
    get_vendor_note_ranges()
    if @vendor_note_range.update_attributes(params[:numeric_range])
      flash[:notice] = 'Range updated successfully'
      redirect_to default_path((@service_provider || @facility), @vendor_note_range.is_disabled)
    else
      render :edit
    end
  end

  def disable_or_enable
    get_vendor_note_ranges()
    if @vendor_note_range.update_attributes!(is_disabled: !@vendor_note_range.is_disabled?)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path((@service_provider || @facility), !@vendor_note_range.is_disabled)
  end

  def destroy
    get_vendor_note_ranges()
    if @vendor_note_range.destroy
      flash[:notice] = 'Range deleted successfully'
      redirect_to default_path((@service_provider || @facility), @vendor_note_range.is_disabled)
    else
      render :edit
    end
  end
  
  private

  def get_vendor_note_ranges()
    if @service_provider.present?
      @vendor_note_range = get_vendor_note_range(@service_provider, params[:id], params[:type])
    else
      @vendor_note_range = get_vendor_note_range(@facility, params[:id], params[:type])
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

  def get_vendor_note_range(company, id= nil, type=nil, disabled= nil)
    vendor_note_ranges = company.vendor_note_ranges 
    return vendor_note_ranges.find_by_id(id) if company && id.present?
    if vendor_note_ranges.present? 
      if  @service_provider.present?
        disabled.nil? ? vendor_note_ranges : vendor_note_ranges.where(is_disabled: disabled,facility_id: nil)    
      else
        disabled.nil? ? vendor_note_ranges : vendor_note_ranges.where(is_disabled: disabled)
      end
    end    
  end

  def default_path(service_provider, disabled=false)
    if @service_provider.present?
      disabled ? service_provider_vendor_note_ranges_path(service_provider_id: service_provider, disabled: disabled) : 
                  service_provider_vendor_note_ranges_path(service_provider_id: service_provider)
    else
      facility_path(service_provider)
    end
  end

  def set_second_level_menu_to_service_provider
    @show_second_level_menu = true
    @selected_nav_link = "service_provider"
  end

end
