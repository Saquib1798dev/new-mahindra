class LrRangesController < DesktopController
  # before_action :management_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu
  before_action :get_facility_and_partner, except: [:number_exist_in_the_range]
  before_action :set_second_level_menu_to_customers
  before_action :management_or_manage_permission
  before_action :only => [:audits] {|l| l.authorize_filter([], true)}


  def index
    disabled = params[:disabled].present? && params[:disabled].to_s == 'true'
    @lr_ranges = lr_ranges(disabled)
    @auto_generate = params[:auto_generate].presence || 'all'
    customer_id = params[:customer_id].presence || params[:shipper_id]
    if customer_id.present?
      shipper = Company.find_by_id(customer_id.to_i)
      fids = shipper.facilities.map(&:id)
      range = params[:customer_id].present? ? @lr_ranges.select{ |range| range.customer_id == nil && range.facility_id == nil } : []
      @lr_ranges = (@lr_ranges.select{ |range| range.customer_id == shipper.try(:id) || fids.include?(range.facility_id)} + range).flatten.compact
    end
    if @auto_generate == "true"
      @lr_ranges = @lr_ranges.select{|range| range.auto_generate == true} 
    elsif @auto_generate == "false"
      @lr_ranges = @lr_ranges.select{|range| range.auto_generate == false}
    end
  end

  def new
    @recod_internal = (params[:recod_internal].present? &&  params[:recod_internal] == "true") ? true : false
    @lr_range = lr_ranges.build
  end

  def create
    @lr_range = lr_ranges.build(params[:numeric_range])
    @lr_range[:company_id] = params[:numeric_range][:company_id]
    @lr_range[:company_id] = @range_owner.id if !@is_self
    
    if @lr_range.save
      flash[:notice] = "Successfully created the range."
      redirect_to default_path(@lr_range.is_disabled)
    else
      @recod_internal = params[:company_id].present? && (params[:numeric_range][:customer_id] == params[:company_id])
      render :action => 'new'
    end
  end

  def edit
    @lr_range = lr_ranges.find(params[:id])
    @recod_internal = @lr_range.company_id == @lr_range.customer_id ? true : false
    raise ShipxException.new("No permission to modify this record", self) if !@is_self && @lr_range.company_id != @range_owner.id
  end

  def update
    @lr_range = lr_ranges.find(params[:id])
    raise ShipxException.new("No permission to modify this record", self) if !@is_self && @lr_range.company_id != @range_owner.id
    if @lr_range.update_attributes(params[:numeric_range])
      flash[:notice] = "Successfully updated the range."
      redirect_to default_path(@lr_range.is_disabled)
    else
      @recod_internal = @lr_range.company_id == @lr_range.customer_id ? true : false
      render :action => 'edit'
    end
  end

  def disable_or_enable
    @lr_range = lr_ranges.find(params[:id])
    if @lr_range.update_attributes!(is_disabled: !@lr_range.is_disabled?)
      flash[:notice] = "Successfully Enable/Disabled the range."
    end
    redirect_to default_path(!@lr_range.is_disabled)
  end

  def destroy
    @lr_range = lr_ranges.find(params[:id])
    raise ShipxException.new("No permission to modify this record", self) if !@is_self && @lr_range.company_id != @range_owner.id
    @lr_range.destroy
    flash[:notice] = "Successfully deleted the range."
    redirect_to default_path(@lr_range.is_disabled)
  end

  def fetch_provided_service
    sp = ServiceProvider.find_by_id(params[:service_provider_id]) if params[:service_provider_id].present?
    @provided_service_list = sp.present? && sp.provided_services.map{|ps| ["#{ps.name} (#{ps.service_opts})", ps.id]}.unshift(['Select', nil]).presence || []
    respond_to do |format|
      format.js
    end
  end

  def generate_utilization_report_formlr_range
    @lr_range = lr_ranges.find(params[:id])
    respond_to do |format|
      format.js { render_to_facebox }
    end
  end

  def generate_utilization_report
    @lr_range = lr_ranges.find(params[:id])
    if SidekiqWorker.is_worker_active?(LrNumberUtilizationReportWorker)
      Rails.logger.info("lr_ranges_controller---generate_utilization_report---LrNumberUtilizationReportWorker---")
      LrNumberUtilizationReportWorker.perform_async(@lr_range.id, current_company.id, params[:lr_range])
    else
      Rails.logger.info("lr_ranges_controller---generate_utilization_report---delayed-job---")
      @lr_range.delay.generate_lr_number_utilization_report_csv(current_company,params[:lr_range])
    end
    if @facility.present?
      redirect_to lr_ranges_path(facility_id: @facility.id)
    else
      redirect_to lr_ranges_path(company_id: @company.id)
    end
    flash[:success] = "Report generation request is placed. Please check after sometime in email"
  end

  def number_exist_in_the_range
    nr = NumericRange.find_by_id params[:id]
    if nr.present?
       start_val = params[:range_start].to_i
       end_val = params[:range_end].to_i
       diff_val = end_val - start_val
       should_be_value = diff_val > 0 && diff_val <= 1000000
      if !params[:checked_range_2].present? && should_be_value && (nr.range_1_start.present? && nr.range_1_end.present? && nr.range_1_start <= start_val && nr.range_1_end >= end_val)
          render json: { range: true }
      elsif params[:checked_range_2].present? && should_be_value && (nr.range_2_start.present? && nr.range_2_end.present? && nr.range_2_start <= start_val && nr.range_2_end >= end_val)
          render json: { range: true }
      else
          render json: { range: false }
      end
    end
  end

  def audits
    lr_range = lr_ranges.find_by_id(params[:id])
    @range_type = lr_range.try(:range_type)
    @audits = lr_range.audits.order(created_at: :asc).last(10).sort_by(&:created_at).reverse
    render_facebox_block
  end

  private

  def default_path(disabled = false)
    if @facility.present?
      lr_ranges_path(facility_id: @facility.id)
    else
      disabled ? lr_ranges_path(company_id: @lr_range.company_id, disabled: disabled) : lr_ranges_path(company_id: @lr_range.company_id)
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

  def lr_ranges(disabled = nil)
    if self_facility?
      disabled.nil? ? @facility.lr_ranges : @facility.lr_ranges.where(is_disabled: disabled)
    elsif @is_self
      ranges = disabled.nil? ? @range_owner.lr_ranges :  @range_owner.lr_ranges.where(is_disabled: disabled)
      if params[:action] == 'index'
        blank_facility = ranges.select { |r| r.facility_id.blank? }.sort_by {|r| r.lr_range_provided_service_name.to_s }
        self_facility = ranges.select { |r| r.facility_id.present? && r.facility.try(:company_id).to_i == @current_company.id }.sort_by { |r| r.facility.try(:name).to_s  }
        rest = (ranges - blank_facility - self_facility).sort_by { |r| r.facility.try(:company).try(:name).to_s + r.lr_range_provided_service_name.to_s }
        blank_facility + self_facility + rest
      else
        ranges
      end
    elsif @facility.present?
      ranges = disabled.nil? ? @range_owner.lr_ranges.by_facility(@facility) : @range_owner.lr_ranges.where(is_disabled: disabled).by_facility(@facility)
    else
      ranges = disabled.nil? ? @range_owner.lr_ranges : @range_owner.lr_ranges.where(is_disabled: disabled)
    end
  end
end
