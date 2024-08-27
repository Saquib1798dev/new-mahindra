# == Schema Information
#
# Table name: fuel_charges
#
#  id               :integer          not null, primary key
#  recorded_date    :datetime
#  fuel_location_id :integer
#  base_fuel_price  :decimal(12, 3)
#  processed        :boolean          default(FALSE)
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#

class FuelChargesController < DesktopController

  before_action :only => [:new, :create, :edit, :update, :destroy] {|c| c.authorize_filter(:can_capture_fuel_rates) }

  def new
    @fuel_charge = FuelCharge.new
  	render_facebox_block
  end 

  def create
    respond_to do |format|
    	@existing_fc = FuelCharge.where(params[:fuel_charge])
      params[:fuel_charge][:processed] = true
    	@fuel_charge = FuelCharge.new(params[:fuel_charge])
    	if @existing_fc.blank? && @fuel_charge.save
    	  flash[:notice] = 'Fuel charge captured successfully.'
    	else 
    	  flash[:error] = 'Could not capture / update fuel charge.'
    	end
    	format.html { redirect_to action: :index }
    end
  end

  def index
  	@fuel_charges = FuelCharge.order("recorded_date DESC").paginate(:page => params[:page], :per_page => 100)
  end

  def edit
  	@fuel_charge = FuelCharge.find(params[:id])
  	render_facebox_block
  end

  def update
    respond_to do |format|
  	  @fc = FuelCharge.find(params[:id])
  	  if @fc.update_attributes!(params[:fuel_charge])
  	    flash[:notice] = 'Successfully updated fuel charge.'
  	  else
  	    flash[:error] = 'Fuel charge updation failed.'
  	  end
  	  format.html { redirect_to action: :index }
  	end
  end

  def destroy
  	@fc = FuelCharge.find(params[:id])
  	if @fc.destroy
  	  flash[:notice] = 'Fuel charge successfully deleted.'
  	else
  	  flash[:error] = 'Could not delete fuel charge.'
  	end
  	redirect_to(fuel_charges_path)
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    search = ActsAsXapian::Search.new([FuelCharge], @display_query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
    @fuel_charges = search.results.collect { |result| result[:model] }.compact
    render :action => 'index'
  end

  def revision_contracts
    set_invoice_type
    revision_tasks = Ct::Task.where("status not in (?) and trackable_type = ? and trackable_id in (select id from revision_request_headers where entityable_type = ? and active = ?)", [Ct::Task::CLOSED], RevisionRequestHeader.to_s, Contract.to_s, true)
    if @invoice_type == CUSTOMER && !(current_user.facility.is_primary || current_user.has_privilege?(:search_consignment_across_facilities))
      revision_tasks = revision_tasks.where(transporter_id: current_company_id, customer_id: current_user.subscribed_customer_ids)
    elsif @invoice_type == CUSTOMER
      revision_tasks= revision_tasks.where(transporter_id: current_company_id)
    elsif @invoice_type == VENDOR
      revision_tasks = revision_tasks.where(customer_id: current_company_id)
    end
    @revision_tasks = revision_tasks.paginate(:page => params[:page], :per_page => 100)
  end

  def revise_contract
    get_revision
    @revision_request_detail= @revision_request_header.revision_request_details.select{|rrd| rrd.field_name == "base_fuel_price"}.last
  end

  def reject_revision
    get_revision
    render_facebox_block
  end

  def update_revision
    get_revision
    params[:state] = "rejected"
    if @contract.reject_fuel_revision(params[:ct_task], current_user, @revision_request_header, @task)
      flash[:notice] = 'Successfully cancelled revision.'
    else
      flash[:error] = 'Unable to Cancel Revision.'
    end
    redirect_to(revision_contracts_fuel_charges_path(:type => @invoice_type))
  end

  private

  def set_invoice_type
    if params[:type].present? && params[:type] == CUSTOMER
      @invoice_type = CUSTOMER
    else
      @invoice_type = VENDOR
    end
  end

  def get_revision
    set_invoice_type
    @task = Ct::Task.find_by_id(params[:task_id])
    @revision_request_header = @task.try(:trackable)
    @contract = @revision_request_header.try(:entityable)
  end
end	
