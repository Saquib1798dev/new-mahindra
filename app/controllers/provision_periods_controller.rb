class ProvisionPeriodsController < DesktopController
  before_action :only => [:close, :close_form] {|c| c.authorize_filter(:can_close_provision_period) }
  before_action :only => [:index] {|c| c.authorize_filter(:view_provision_dashboard) }

  def index
    if params[:period_type] == ProvisionPeriod::CLOSED
      respond_to do |format|
        format.json {render json: {closed_provision_periods: current_company.closed_provision_periods.order("created_at DESC").map{ |p| p.react_data_json(current_user) } }, status: 200 }
      end
    else
      @active_provision_periods = current_company.active_provision_periods.map{ |p| p.react_data_json(current_user) }
      render layout: "application_react"
    end
  end

  def close_form
    @provision_period = ProvisionPeriod.find_by_id(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def close
    provision_period = ProvisionPeriod.find_by_id(params[:id])
    attrs = {event_type: Event::CLOSED, description: params[:provision][:notes]}
    if provision_period.submit!(attrs)
      flash[:notice] = "Provision Period Closed Successfully"
      redirect_to request.referer
    else
      if provision_period.errors.try(:messages).present?
        flash[:error] =  provision_period.errors.messages[:base][0]
      else
        flash[:notice] = "Unable to Close Provision Period"
      end
      redirect_to request.referer
    end
  end  

  def get_facilities_list
    @provision_period = ProvisionPeriod.find_by_id(params[:id])
    if current_user.has_privilege?(:search_consignment_across_facilities)
      query = params[:type] == "RevenueProvisionDetail" ? @provision_period.revenue_provision_details : @provision_period.cost_provision_details
    else
      internal_order_ids = current_user.subscribed_internal_order_ids
      query = params[:type] == "RevenueProvisionDetail" ? 
                              @provision_period.revenue_provision_details.where(internal_order_id: internal_order_ids) :
                              @provision_period.cost_provision_details.where(internal_order_id: internal_order_ids)
    end
    facilities = Facility.where(id: query.group('facility_id').pluck('facility_id')).joins(:company).select('facilities.id, facilities.code, facilities.company_id, companies.name AS company_name').map{|f| {label: "#{f.company_name} - #{f.code}", value: f.id}}
    respond_to do |format|
      format.json {render json: {facilities: facilities.unshift({label: "Select All", value: "nil"})}, 
                                 status: 200 }
    end
  end

  def get_internal_order_list
    @provision_period = ProvisionPeriod.find_by_id(params[:id])
    if current_user.has_privilege?(:search_consignment_across_facilities)
      query =  @provision_period.provision_details
    else
      query =  @provision_period.provision_details.where(internal_order_id: current_user.subscribed_internal_order_ids)
    end
    
    internal_orders = InternalOrder.where(id: query.group('internal_order_id').pluck('internal_order_id')).select('id, number').map{|f| {label: f.number, value: f.id}}
    respond_to do |format|
      format.json {render json: {internal_orders: internal_orders.unshift({label: "Select All", value: "nil"})}, 
                                 status: 200 }
    end
  end

  def all_provision_details
    @provision_period = ProvisionPeriod.find_by_id(params[:id])
    if params[:transport_order_number].present? || params[:from_react].to_s == "true"
      if current_user.has_privilege?(:search_consignment_across_facilities)
        query = @provision_period.provision_details       
      else
        query = @provision_period.provision_details.where(internal_order_id: current_user.subscribed_internal_order_ids) 
      end
    end
    
    if params[:transport_order_number].present?
      query = query.where(transport_order_number: params[:transport_order_number])
      preloadable_asc = [:facility_only_with_code_and_ref, :internal_order_only_with_number]
      @all_provision_details = query.preload(preloadable_asc).reverse_order.limit(params[:limit].presence || 50).map(&:react_data_json)
      respond_to do |format|
        format.json {render json: {all_provision_details: @all_provision_details}, status: 200 }
      end
    elsif params[:from_react].to_s == "true"
      query = query.where(status: params[:status], type: params[:type], provision_date: params[:from_date].to_datetime..params[:to_date].to_date.end_of_day)
      query = query.where(facility_id: params[:facility_id]) unless params[:facility_id].to_i.zero?
      query = query.where(internal_order_id: params[:internal_order_id]) unless params[:internal_order_id].to_i.zero?
      preloadable_asc = [:facility_only_with_code_and_ref, :internal_order_only_with_number]
      @all_provision_details = query.preload(preloadable_asc).reverse_order.limit(params[:limit].presence || 50).map(&:react_data_json)
      respond_to do |format|
        format.json {render json: {all_provision_details: @all_provision_details}, status: 200 }
      end
    else
      @status = (params[:status] == "failed" ? ProvisionDetail::FAILED : ProvisionDetail::VALID_STATUSES).map{ |s| {label: s.humanize , value: s}}
      render layout: "application_react"
    end
  end

end