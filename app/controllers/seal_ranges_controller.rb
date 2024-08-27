class SealRangesController < DesktopController
  before_action :set_menu_to_settings
  before_action :set_second_level_menu
  before_action :get_facility_and_partner, except: [:number_exist_in_the_range]
  before_action :set_second_level_menu_to_customers
  before_action :management_or_manage_permission

  def index
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    @seal_ranges = seal_ranges(disabled)
    customer_id = params[:customer_id].presence || params[:shipper_id]
    if customer_id.present?
      shipper = Company.find_by_id(customer_id.to_i)
      fids = shipper.facilities.map(&:id)
      range = params[:customer_id].present? ? @seal_ranges.select{ |range| range.customer_id == nil && range.facility_id == nil } : []
      @seal_ranges = (@seal_ranges.select{ |range| range.customer_id == shipper.try(:id) || fids.include?(range.facility_id)} + range).flatten.compact
    end
  end

  def new
    @seal_range = seal_ranges.build
  end

  def create
    params[:numeric_range][:company_id] = @company.id if params[:numeric_range][:company_id].blank?
    @seal_range = seal_ranges.build(params[:numeric_range])
    @seal_range[:company_id] = params[:numeric_range][:company_id]
    @seal_range[:company_id] = @range_owner.id if !@is_self

    if @seal_range.save
      flash[:notice] = "Successfully created the range"
      redirect_to default_path(@seal_range.is_disabled)
    else
      render :action => 'new'
    end
  end

  def edit
    @seal_range = seal_ranges.find(params[:id])
    raise ShipxException.new("No permission to modify this record", self) if !@is_self && @seal_range.company_id != @range_owner.id
  end

  def update
    @seal_range = seal_ranges.find(params[:id])
    raise ShipxException.new("No permission to modify this record", self) if !@is_self && @seal_range.company_id != @range_owner.id
    if @seal_range.update_attributes(params[:numeric_range])
      flash[:notice] = "Successfully updated the range."
      redirect_to default_path(@seal_range.is_disabled)
    else
      render :action => 'edit'
    end
  end

  def destroy
    @seal_range = seal_ranges.find(params[:id])
    raise ShipxException.new("No permission to modify this record", self) if !@is_self && @seal_range.company_id != @range_owner.id
    @seal_range.destroy
    flash[:notice] = "Successfully deleted the range."
    redirect_to default_path(@seal_range.is_disabled)
  end

  # def generate_utilization_report_form
  #   @seal_range = seal_ranges.find(params[:id])
  #   respond_to do |format|
  #     format.js { render_to_facebox }
  #   end
  # end

  def disable_or_enable
    @seal_range = seal_ranges.find(params[:id])
    if @seal_range.update_attributes!(is_disabled: !@seal_range.is_disabled?)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path(!@seal_range.is_disabled)
  end

  def number_exist_in_the_range
    nr = NumericRange.find_by_id(params[:id])
    if nr.present?
      start_value = params[:range_start].to_i
      end_value = params[:range_end].to_i
      diff_value = end_value - start_value
      should_be_value = diff_value > 0 && diff_value <= 1000000
      if !params[:checked_range_2].present?  && should_be_value && (nr.range_1_start.present? && nr.range_1_end.present? && nr.range_1_start <= start_value && nr.range_1_end >= end_value)
        render json: { range: true }
      elsif params[:checked_range_2].present? && should_be_value && (nr.range_2_start.present? && nr.range_2_end.present? && nr.range_2_start <= start_value && nr.range_2_end >= end_value)
        render json: { range: true }
      else
        render json: { range: false }
      end
    end
  end

  # def generate_utilization_report
  #   @seal_range = seal_ranges.find(params[:id])
  #   @seal_range.delay.generate_seal_number_utilization_report_csv(current_company,params[:seal_range])
  #   if @facility.present?
  #     redirect_to seal_ranges_path(facility_id: @facility.id)
  #   else
  #     redirect_to seal_ranges_path(company_id: @company.id)
  #   end
  #   flash[:success] = "Report generation request is placed. Please check after sometime in email"
  # end
 
  private

  def default_path(disabled = false)
    if @facility.present?
      seal_ranges_path(facility_id: @facility.id)
    else
      disabled ? seal_ranges_path(company_id: @company, disabled: disabled) :
                seal_ranges_path(company_id: @company)
    end
  end

  def set_second_level_menu
    @show_second_level_menu = true
    if service_provider? || shipper?
      @selected_nav_link = "facilities"
    elsif current_user.is_tt?
      @selected_nav_link = "admin/staffs"
    end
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

  def set_second_level_menu_to_customers
    @show_second_level_menu = true
    if @is_self
      @selected_nav_link = "facilities"
    else
      @selected_nav_link = "customers"
    end
  end

  def self_facility?
    @is_self && @facility.present?
  end
  
  def seal_ranges(disabled = nil)
    if self_facility?
      disabled.nil? ? @facility.seal_ranges : @facility.seal_ranges.where(is_disabled: disabled)
    elsif @is_self
      ranges = disabled.nil? ? @range_owner.seal_ranges :  @range_owner.seal_ranges.where(is_disabled: disabled)
    elsif @facility.present?
      ranges = disabled.nil? ? @range_owner.seal_ranges.by_facility(@facility) : @range_owner.seal_ranges.where(is_disabled: disabled).by_facility(@facility)
    else
      ranges = disabled.nil? ? @range_owner.seal_ranges : @range_owner.seal_ranges.where(is_disabled: disabled)
    end
  end
end
