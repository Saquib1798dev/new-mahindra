class InternalOrdersController < DesktopController
  before_action :service_provider_login_required
  before_action :get_current_company
  before_action :get_internal_order, :except => [:index, :criteria]
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_service_provider

  def index
    respond_to do |format|
      format.html {render layout: "application_react"}
      format.json {render json: {internal_orders: get_criteria_based_data.map{|_io| {id: _io.id, number: _io.number, customer: _io.customer.try(:code).present? ? "#{_io.customer.try(:name)}(#{_io.customer.try(:code).to_s})" : _io.customer.try(:name) , start_date: TranstechHelper.notify_date_without_time(_io.start_date), end_date: TranstechHelper.notify_date_without_time(_io.end_date), invoice_facility: _io.invoice_facility.try(:code).present? ? "#{_io.invoice_facility.try(:name)}(#{_io.invoice_facility.try(:code)})" : _io.invoice_facility.try(:name) ,hold: _io.is_commercial_hold?}}}}
    end
  end

  def criteria
    customers = @current_company.customers.where(id: @current_company.customer_internal_orders.pluck(:customer_id)).select(["companies.id", "companies.name","companies.code"])
    facilities = Facility.where(company_id: customers.map(&:id), id: @current_company.customer_internal_orders.pluck(:invoice_facility_id)).select([:id, :name,:code])
    respond_to do |format|
      format.json {render json: {customers: customers.map{|c| {value: c.id, label: c.try(:code).present? ? "#{c.name} (#{c.try(:code).to_s})" : "#{c.name}"}}.unshift({value: nil, label: "Select"}), facilities: facilities.map{|c| {value: c.id, label: c.try(:code).present? ? "#{c.name} (#{c.try(:code).to_s})" : "#{c.name}"}}.unshift({value: nil, label: "Select"})}}
    end
  end

  protected

  def get_criteria_based_data
    query = @current_company.customer_internal_orders
    query = query.where(status: params[:status].presence || InternalOrder::OPEN)
    query = query.where(number: params[:number]) if params[:number].present?
    query = query.where(customer_id: params[:customer_id]) if params[:customer_id].present?
    query = query.where(invoice_facility_id: params[:invoice_facility_id]) if params[:invoice_facility_id].present?
    query = query.where("((? BETWEEN start_date AND end_date) OR (? BETWEEN start_date AND end_date))", Date.parse(params[:start_date]), Date.parse(params[:end_date])) if params[:start_date].present? && params[:end_date].present?
    query.order('created_at desc').preload(:customer, :invoice_facility, :holds).paginate(:page => params[:page]|| 1, :per_page => 30)
  end

  def get_current_company
    @current_company = current_user.employed_by
  end

  def get_internal_order
    @internal_order = @current_company.customer_internal_orders.where(id: params[:id]).last
    if @internal_order.blank?
      flash[:notice] = 'No such internal_order found.'
      redirect_to internal_orders_path
    end
  end

  def set_second_level_menu_to_service_provider
    @show_second_level_menu = true
    @selected_nav_link = "service_provider"
  end
end
