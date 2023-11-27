class PickupRequestRangesController < DesktopController
  before_filter :manage_branches_or_customers
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu
  before_filter :get_facility_and_comapny
  before_filter :get_facility_and_partner


  def index
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    @pr_ranges = pickup_request_ranges(disabled)
  end

  def new
    @pr_range = pickup_request_ranges.build
  end

  def create
    @pr_range = pickup_request_ranges.build(params[:numeric_range])
    if @pr_range.save
      flash[:notice] = "Range succesfully created"
      redirect_to default_path(@pr_range.is_disabled)
    else
      render :new
    end
  end

  def edit
    @pr_range = pickup_request_ranges.find_by_id(params[:id])
    if @pr_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path(@pr_range.try(:is_disabled))
    end
  end

  def update
    @pr_range = pickup_request_ranges.find_by_id(params[:id])
    if @pr_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path(@pr_range.try(:is_disabled))
    elsif @pr_range.update_attributes(params[:numeric_range])
      flash[:notice] = 'Range update successful'
      redirect_to default_path(@pr_range.is_disabled)
    else
      render :edit
    end
  end

  def disable_or_enable
    @pr_range = pickup_request_ranges.find(params[:id])
    if @pr_range.update_attributes!(is_disabled: !@pr_range.is_disabled?)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path(!@pr_range.is_disabled)
  end

  def destroy
    @pr_range = pickup_request_ranges.find_by_id(params[:id])
    if @pr_range.blank?
      flash[:error] = 'No such range found'
      redirect_to default_path(@pr_range.try(:is_disabled))
    elsif @pr_range.destroy
      flash[:notice] = 'Range delete successful'
      redirect_to default_path(@pr_range.is_disabled)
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
    @facility.present? ? facility_path(@facility) : ( disabled ? pickup_request_ranges_path(company_id: @company, disabled: disabled) : pickup_request_ranges_path(company_id: @company) )
  end

  def get_facility_and_partner
    @facility = Facility.find_by_id(params[:facility_id])
    @company = @facility.present? ? @facility.company : ServiceProvider.find_by_id(params[:company_id])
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


  def self_facility?
    @is_self && @facility.present?
  end

  def pickup_request_ranges(disabled = nil)
    if self_facility?
      disabled.nil? ? @facility.pickup_request_ranges : @facility.pickup_request_ranges.where(is_disabled: disabled)
    elsif @is_self
      ranges = disabled.nil? ? @range_owner.pickup_request_ranges :  @range_owner.pickup_request_ranges.where(is_disabled: disabled)
      if params[:action] == 'index'
        blank_facility = ranges.select { |r| r.facility_id.blank? }.sort_by {|r| r.pr_range_provided_service_name.to_s }
        self_facility = ranges.select { |r| r.facility_id.present? && r.facility.try(:company_id).to_i == @current_company.id }.sort_by { |r| r.facility.try(:name).to_s  }
        rest = (ranges - blank_facility - self_facility).sort_by { |r| r.facility.try(:company).try(:name).to_s + r.pr_range_provided_service_name.to_s }
        blank_facility + self_facility + rest
      else
        ranges
      end
    elsif @facility.present?
      ranges = disabled.nil? ? @range_owner.pickup_request_ranges.by_facility(@facility) : @range_owner.pickup_request_ranges.where(is_disabled: disabled).by_facility(@facility)
    else
      ranges = disabled.nil? ? @range_owner.pickup_request_ranges : @range_owner.pickup_request_ranges.where(is_disabled: disabled)
    end
  end

  def get_pickup_request_range(facility, id)
    facility.pickup_request_range if facility.try(:pickup_request_range) && facility.pickup_request_range.id == id.to_i
  end
end
