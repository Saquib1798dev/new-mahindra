class PaymentsController < DesktopController
  include Rack::Utils
  before_action :only => [:dashboard] {|c| c.authorize_filter([:view_customer_payment_dashboard, :view_vendor_payment_dashboard]) }
  before_action :set_invoice_type
  def dashboard
    @tab=params[:tab].presence || "payments"
    if @tab == "receipts" && !current_user.has_privilege?(:view_customer_payment_dashboard)
      redirect_to_referer_or_default dashboard_path
      return
    end
    if @tab == "payments" && !current_user.has_privilege?(:view_vendor_payment_dashboard)
      redirect_to_referer_or_default dashboard_path
      return
    end

    @start_date = params[:start_date].present? ? Date.parse(params[:start_date]) : 1.month.ago
    @end_date = params[:end_date].present? ? Date.parse(params[:end_date]) : DateTime.now
    @start_date = @end_date.ago(1.month) if @end_date < @start_date
    @query = params[:q].to_s
    @referer = "payments#dashboard?tab=#{@tab}"
    if @query.present?
      query_str = @query + " payment_date:"+ @start_date.strftime("%Y%m%d") + ".." + @end_date.strftime("%Y%m%d")
      query_str = (@tab == "receipts" ?  "recipient:#{current_company.id} " : "sender:#{current_company.id} ") + query_str

      search = ActsAsXapian::Search.new([Payment], query_str, limit: DEFAULT_SEARCH_PAGE_SIZE, sort_by_prefix: "payment_date", sort_by_ascending: false)

      @payments = search.results.collect{|result| result[:model]}&.compact.presence || []
      @search_result = true if @payments.present?
    else 
      @payments = @tab == "receipts" ? Payment.where(payee_id: current_company.id) : Payment.where(payor_id: current_company.id)
      @payments = @payments.where(payment_date:  @start_date.beginning_of_day..@end_date.end_of_day)
      @payments = @payments.where(active: true).order(:payment_date).reverse_order
    end
    @payments = @payments.paginate(page: params[:page].presence || 1)

  end

#### Not used but leaving it for now - nkj
#  def search
#    referer = params[:referer]
#    tab = parse_nested_query(referer.split('#')[1].split('?')[1])['tab']
#    redirect_to dashboard_payments_url(q: params[:q], tab: tab)
#  end

  private

  def set_invoice_type
    # For creating sub menu
    if params[:tab].present? && params[:tab] == "receipts"
      @invoice_type = CUSTOMER
    else
      @invoice_type = VENDOR
    end
  end


end
