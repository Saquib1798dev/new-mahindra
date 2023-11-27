class ManifestRangesController < DesktopController
  before_filter :manage_branches_or_customers
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu
  before_filter :get_facility_and_comapny

  def index
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    @manifest_ranges = manifest_ranges(disabled)
  end

  def new
    @manifest_range = manifest_ranges.build
  end

  def create
    @manifest_range = manifest_ranges.build(params[:numeric_range])
    if @manifest_range.save
      flash[:notice] = "Range succesfully created"
      redirect_to default_path(@manifest_range.is_disabled)
    else
      render :new
    end
  end

  def edit
    @manifest_range = manifest_ranges.find_by_id(params[:id])
    if @manifest_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    end
  end

  def update
    @manifest_range = manifest_ranges.find_by_id(params[:id])
    if @manifest_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    elsif @manifest_range.update_attributes(params[:numeric_range])
      flash[:notice] = 'Range update successul'
      redirect_to default_path(@manifest_range.is_disabled)
    else
      render :edit
    end
  end

  def disable_or_enable
    @manifest_range = manifest_ranges.find(params[:id])
    if @manifest_range.update_attributes!(is_disabled: !@manifest_range.is_disabled?)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path(!@manifest_range.is_disabled)
  end

  def destroy
    @manifest_range = manifest_ranges.find_by_id(params[:id])
    if @manifest_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    elsif @manifest_range.destroy
      flash[:notice] = 'Range delete successul'
      redirect_to default_path(@manifest_range.is_disabled)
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
    @facility.present? ? facility_path(@facility) : ( disabled ? manifest_ranges_path(company_id: @company, disabled: disabled) :
                                                                 manifest_ranges_path(company_id: @company))
  end

  def manifest_ranges(disabled = nil)
    ranges = @company.manifest_ranges.where(facility_id: @facility)
    ranges = ranges.where(is_disabled: disabled) unless disabled.nil?
    ranges
  end

  def get_manifest_range(facility, id)
    facility.manifest_range if facility.try(:manifest_range) && facility.manifest_range.id == id.to_i
  end
end
