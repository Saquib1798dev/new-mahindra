class CustomRangesController < DesktopController
  before_action :manage_branches_or_customers
  before_action :set_menu_to_settings
  before_action :set_second_level_menu
  before_action :get_facility_and_partner
  before_action :set_second_level_menu_to_customers

  def index
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    @custom_ranges = custom_ranges(disabled)
  end

  def new
    @custom_range = custom_ranges.build
  end

  def create
    @custom_range = custom_ranges.build(params[:numeric_range])
    if @custom_range.save
      flash[:notice] = "Range succesfully created"
      redirect_to default_path(@custom_range.is_disabled)
    else
      render :new
    end
  end

  def edit
    @custom_range = custom_ranges.find_by_id(params[:id])
    if @custom_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    end
  end

  def update
    @custom_range = custom_ranges.find_by_id(params[:id])
    if @custom_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    elsif @custom_range.update_attributes(params[:numeric_range])
      flash[:notice] = 'Range update successul'
      redirect_to default_path(@custom_range.is_disabled)
    else
      render :edit
    end
  end

  def disable_or_enable
    @custom_range = custom_ranges.find(params[:id])
    if @custom_range.update_attributes!(is_disabled: !@custom_range.is_disabled?)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path(!@custom_range.is_disabled)
  end

  def destroy
    @custom_range = custom_ranges.find_by_id(params[:id])
    if @custom_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path
    elsif @custom_range.destroy
      flash[:notice] = 'Range delete successul'
      redirect_to default_path(@custom_range.is_disabled)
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

  def set_second_level_menu_to_customers
    @show_second_level_menu = true
    if @is_self
      @selected_nav_link = "facilities"
    else
      @selected_nav_link = "customers"
    end
  end

  def get_facility_and_partner
    @facility = Facility.find_by_id(params[:facility_id])
    @company = @facility.present? ? @facility.company : Company.find_by_id(params[:company_id])
    if @company.present? 
      if current_company.id == @company.id
        @is_self = true
        @range_owner = @company
      elsif current_company.is_a?(ServiceProvider) && current_company.customer?(@company.id) 
        @partner_type = :customer
        @partner = @company
        @is_self = false
        @range_owner = current_company
      elsif current_company.vendor?(@company.id) 
        @partner_type = :vendor
        @partner = @company
        @is_self = false
        @range_owner = @partner
      else
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(dashboard_path)
      end
    else
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(dashboard_path)
    end
  end

  def default_path(disabled = false)
    a = "company_id"
    _h = params[:customer_id] if params[:customer_id].present?
    _h = params[:company_id] if params[:company_id].present?
    _h = params[:facility_id] && a = "facility_id" if params[:facility_id].present?
    disabled ? custom_ranges_path(a.to_sym => _h, disabled: disabled) : 
                    custom_ranges_path(a.to_sym => _h)
  end

  def custom_ranges(disabled = nil)
    ranges = @company.custom_ranges.where(facility_id: @facility)
    ranges = ranges.where(is_disabled: disabled) unless disabled.nil?
    ranges
  end

  def get_custom_range(facility, id)
    facility.custom_range if facility.try(:custom_range) && facility.custom_range.id == id.to_i
  end
end
