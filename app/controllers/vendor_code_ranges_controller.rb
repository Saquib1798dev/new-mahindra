class VendorCodeRangesController < DesktopController
  before_action :manage_branches_or_customers
  before_action :set_menu_to_settings
  before_action :set_second_level_menu
  before_action :get_facility_and_comapny

  def index
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    @vendor_code_ranges = vendor_code_ranges(disabled)
  end

  def new
    @vendor_code_range = vendor_code_ranges.build
  end

  def create
    @vendor_code_range = vendor_code_ranges.build(params[:numeric_range])
    if @vendor_code_range.save
      flash[:notice] = "Range successfully created"
      redirect_to default_path(@vendor_code_range.is_disabled)
    else
      render :new
    end
  end

  def edit
    @vendor_code_range = vendor_code_ranges.find_by_id(params[:id])
    if @vendor_code_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    end
  end

  def update
    @vendor_code_range = vendor_code_ranges.find_by_id(params[:id])
    if @vendor_code_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    elsif @vendor_code_range.update_attributes(params[:numeric_range])
      flash[:notice] = 'Range update successful'
      redirect_to default_path(@vendor_code_range.is_disabled)
    else
      render :edit
    end
  end

  def disable_or_enable
    @vendor_code_range = vendor_code_ranges.find(params[:id])
    if @vendor_code_range.update_attributes!(is_disabled: !@vendor_code_range.is_disabled?)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path(!@vendor_code_range.is_disabled)
  end

  def destroy
    @vendor_code_range = vendor_code_ranges.find_by_id(params[:id])
    if @vendor_code_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    elsif @vendor_code_range.destroy
      flash[:notice] = 'Range deleted successfully'
      redirect_to default_path(@vendor_code_range.is_disabled)
    else
      render :edit
    end
  end

  private

  def set_second_level_menu
    @show_second_level_menu = true
    if service_provider? || shipper?
      @selected_nav_link = "facilities"
    elsif current_user.is_tt?
      @selected_nav_link = "admin/staffs"
    end
  end

  def get_facility_and_comapny
    @facility = Facility.find_by_id(params[:facility_id])
    @company = @facility.present? ? @facility.company : ServiceProvider.find_by_id(params[:company_id])
    if @company.blank?  || current_company.id != @company.id
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(dashboard_path)
    end
  end

  def default_path(disabled = false)
    @facility.present? ? facility_path(@facility) : ( disabled ? vendor_code_ranges_path(company_id: @company, disabled: disabled) :
                                                                vendor_code_ranges_path(company_id: @company) )
  end

  def vendor_code_ranges(disabled = nil)
    ranges = @company.vendor_code_ranges.where(facility_id: @facility)
    ranges = ranges.where(is_disabled: disabled) unless disabled.nil?
    ranges
  end

  def get_vendor_code_range(facility, id)
    facility.vendor_code_range if facility.try(:vendor_code_range) && facility.vendor_code_range.id == id.to_i
  end

end
