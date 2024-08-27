# == Schema Information
#
# Table name: reconciliations
#
#  id                :integer          not null, primary key
#  file_upload_id    :integer
#  customer_id       :integer
#  vendor_id         :integer
#  status            :string(15)
#  invoice_type      :string(15)
#  reference_number  :string(50)
#  date_type         :string(50)
#  start_date        :datetime
#  end_date          :datetime
#  uploaded_row_size :integer
#  creator_id        :integer
#  updater_id        :integer
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  notes             :string(255)
#  reason            :string(255)
#

class ReconciliationsController < DesktopController
  before_action :only => [:index, :show, :new, :create, :recompute, :destroy, :search] {|c| c.authorize_filter([:view_customer_reconcile, :view_vendor_reconcile]) }
	before_action :get_reconcile, except: [:index, :new, :create, :search]
	before_action :set_invoice_type
	before_action :set_menu_to_invoices

	def index
		@reconciliations = current_user.active_reconciliations(@invoice_type, params[:page])
	end

	def new
		@reconcile = Reconciliation.new()
		@reconcile.build_file_upload
	end

	def create
		@reconcile = Reconciliation.new(params[:reconciliation])
    if @reconcile.build_file_upload(params[:reconciliation][:file_upload_attributes]) && @reconcile.save
    	flash[:notice] = "Successfully Created."
      redirect_to reconciliations_path(type: @invoice_type)
    else
      render :action => 'new'
    end
	end

	def show
		render_facebox_block
	end

  def recompute
    flash[:notice] = @reconcile.offline_recompute ? "Recomputation of charges may take some time, please comeback later." : "Unable to Recompute"
    redirect_to reconciliations_path(type: @invoice_type)
  end

  def destroy
    @reconcile.destroy
    flash[:notice] = "Successfully destroyed ."
    redirect_to reconciliations_path(type: @invoice_type)
  end

  def check_for_close
    @count = @reconcile.pending_reconcile_details.count
    @reconcile_details = @reconcile.pending_reconcile_details.paginate(page: params[:page], per_page: 40)
  end

  def close
    flash[:notice] = @reconcile.close!(params[:reconciliation]) ? "Successfully Closed." : "Unable to Close"
    redirect_to reconciliations_path(type: @invoice_type)
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    q  = params[:q]
    sender = params[:type] == "customer" ? current_company.id : ""
    recipient = params[:type] == "vendor" ? current_company.id : ""
    if q.present?
      query = sender.present? ? "sender:#{sender}" : "recipient:#{recipient}"
      query = query + current_user.add_data_security_to_invoice_search(params[:type])
      query = query + " #{q}"
      search = ActsAsXapian::Search.new([Reconciliation], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      reconciliations = search.results.collect { |result| result[:model] }.compact
      @reconciliations = reconciliations.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    else
      @invoices = []
    end
    render :action => 'index'
  end

	private

	def set_invoice_type
		return get_reconcile_invoice_type if @reconcile.present?
    if params[:type].present? && params[:type] == CUSTOMER
      @invoice_type = CUSTOMER
    else
      @invoice_type = VENDOR
    end
  end

  def get_reconcile_invoice_type
    @invoice_type = @reconcile.customer_id == current_company_id ? VENDOR : CUSTOMER
  end

  def get_reconcile
  	if params[:id].present?
  		@reconcile = Reconciliation.find_by_id(params[:id])
  	else
  		flash[:error] = "No such Reconciliation found."
      redirect_to reconciliation_path
  	end
  end
end
