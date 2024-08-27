# == Schema Information
#
# Table name: reconcile_details
#
#  id                      :integer          not null, primary key
#  reconcile_id            :integer
#  reconcilable_id         :integer
#  reconcilable_number     :string(255)
#  reconcilable_type       :string(25)
#  state                   :string(30)
#  is_closed               :boolean          default(TRUE)
#  add_on                  :boolean          default(FALSE)
#  is_resolved             :boolean          default(FALSE)
#  total_charge            :decimal(12, 3)
#  weight                  :decimal(12, 3)
#  billable_weight         :decimal(12, 3)
#  weight_measure          :string(15)
#  billable_weight_measure :string(25)
#  invoice_number          :string(35)
#  vehicle_number          :string(15)
#  vehicle_type            :string(255)
#  product_category        :string(255)
#  truck_category_id       :integer
#  no_of_units             :integer
#  charge_attrs            :text
#  reconcilable_ref1       :string(255)
#  reconcilable_ref2       :string(255)
#  reconcilable_ref3       :string(255)
#  charge_ref1             :string(255)
#  charge_ref2             :string(255)
#  charge_ref3             :string(255)
#  reason                  :string(255)
#  remark                  :string(255)
#  notes                   :string(255)
#  creator_id              :integer
#  updater_id              :integer
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  invoice_date            :datetime
#  can_recompute           :boolean
#

class ReconcileDetailsController < DesktopController
  before_filter :login_required
	before_filter :get_reconcile_detail, except: [:index, :bulk_resolve_form, :bulk_resolve_update, :refreshed_reconcile_details, :reprocess_errored_reconcile_details]
	before_filter :get_reconcile, only: [:index, :show, :update, :bulk_resolve_form, :reconciliation_charge_details, :bulk_resolve_update, :refreshed_reconcile_details, :reprocess_errored_reconcile_details]
	before_filter :set_invoice_type
	before_filter :set_menu_to_invoices
  before_filter :only => [:index, :show] {|c| c.authorize_filter(:view_customer_reconcile, :view_vendor_reconcile) }
  before_filter :only => [:bulk_resolve_form, :bulk_resolve_update, :reconciliation_charge_details] {|c| c.authorize_filter(:can_manage_bulk_reconcile) }

	def index
		@reconcile_details = @reconcile.reconcile_details.where(state: params[:state]).paginate(page: params[:page], per_page: 40)

		if @reconcile_details.present?
			render "error_index" if !ReconcileDetail::MATCHED_STATES.include?(params[:state])
		else
			redirect_to reconciliations_path(:type => @invoice_type)
		end
	end

	def show
	end

	def edit_reconcilable
		@service_provider = @reconcilable.is_a?(Challan) ? @reconcilable.shipper : @reconcilable.service_provider
		@reconcilable = @reconcilable.try(:master_lr) if params[:product].present?
	end

	def update_reconcilable
		@reconcilable = @reconcilable.try(:master_lr) if params[:product].present?
		notice = "Successfully Updated."
		notice += " Recomputation of charges may take some time" if params[:weight].present?
		flash[:notice] = @reconcilable.update_attributes(params[@reconcilable.class.to_s.downcase.to_sym]) ? notice : "Unable to Update"
		redirect_to reconcile_detail_path(@reconcile_detail)
	end

	def update
		state = @reconcile_detail.state
      if params[:commit] == "Mark"
        params[:reconcile_detail] = params[:reconcile_detail].merge({state: ReconcileDetail::IN_PROGRESS, user_assigned: @current_user.name, start_time:  DateTime.now})
        flash[:notice] = @reconcile_detail.mark_as_in_progress_with_error_handling(params[:reconcile_detail]) ? "Marked as In Progress" : "Failed to mark as In Progress"
      else
         params[:reconcile_detail] = params[:reconcile_detail].merge({state: ReconcileDetail::RESOLVED, is_resolved: true})
         flash[:notice] = @reconcile_detail.resolve!(params[:reconcile_detail]) ? "Successfully Resolved." : "Unable to Resolve"
      end
		redirect_to reconcile_details_path(reconcile_id: @reconcile.try(:id), state: state)
	end

  def bulk_resolve_form
      relations_to_preload = {reconcilable: [:contract, {rating_rule: :lane}, :charge_line_items, :invoice,
                                            :outsourced_from_lr, :provided_service_option,
                                            :transport_order_extension]}
      _state = params[:state] == "both" ? ["pending","in_progress"] : params[:state]
      @reconcile_details = @reconcile.reconcile_details.where(state: _state).preload(relations_to_preload).paginate(page: params[:page],  per_page: 500)
      total_charge_differences            = @reconcile_details.map(&:charge_difference)
      @range_of_total_charge_differences  = [total_charge_differences.min, total_charge_differences.max]
      total_charge_diff_percentage           = @reconcile_details.map(&:total_charge_difference_percentage)
      total_charge_diff_percentage.select! { |cd| cd.is_a? Numeric }
      @range_of_total_charge_diff_percentage = [total_charge_diff_percentage.min, total_charge_diff_percentage.max]
      @state = params[:state]
  end

  def bulk_resolve_update
      @total_selected = params[:reconcile_details][:selected].to_h.count
      @success_reconcile_count = 0
      @fail_reconcile_count = 0
      error_value = []
      if params[:commit] == "Mark"
          params[:reconcile_detail] = params[:reconcile_detail].merge({state: ReconcileDetail::IN_PROGRESS, user_assigned: @current_user.name, start_time:  DateTime.now})
          params[:reconcile_details][:selected].each do |key, value|
          if value[:selected] == "1"
            @reconcile_detail = @reconcile.reconcile_details.find_by_id(key)
            @reconcilable     = @reconcile_detail.reconcilable
            if @reconcile_detail.mark_as_in_progress_with_error_handling(params[:reconcile_detail])
              @success_reconcile_count += 1
            else
              Rails.logger.info("Bulk reconcile for #{@reconcile_detail.reconcilable_number} failed with #{@reconcile_detail.errors.full_messages.join(",")}")
              error_value += ["#{@reconcilable.type}#: #{@reconcile_detail.reconcilable_number} : #{@reconcile_detail.errors.full_messages.join(",")}"]
              @fail_reconcile_count += 1
            end
          end
        end
      else
        params[:reconcile_detail] = params[:reconcile_detail].merge({state: ReconcileDetail::RESOLVED, is_resolved: true})
        params[:reconcile_details][:selected].each do |key, value|
          if value[:selected] == "1"
            @reconcile_detail = @reconcile.reconcile_details.find_by_id(key)
            @reconcilable     = @reconcile_detail.reconcilable
            if @reconcile_detail.resolve_with_error_handling(params[:reconcile_detail])
              @success_reconcile_count += 1
            else
              Rails.logger.info("Bulk reconcile for #{@reconcile_detail.reconcilable_number} failed with #{@reconcile_detail.errors.full_messages.join(",")}")
              error_value += ["#{@reconcilable.type}#: #{@reconcile_detail.reconcilable_number} : #{@reconcile_detail.errors.full_messages.join(",")}"]
              @fail_reconcile_count += 1
            end
          end
        end
      end
       _msg =  params[:commit] == "Mark" ? "Marked as In Progress" : "Resolved discrepancies"
      if @fail_reconcile_count > 0
        flash[:notice] = "#{_msg} for #{@success_reconcile_count} #{@reconcilable.type}s out of #{@total_selected} selected."
        flash[:error] = error_value.safe_join_for_html("<br/>")
      else
        flash[:notice] = "#{_msg} for #{@success_reconcile_count} #{@reconcilable.type}s out of #{@total_selected} selected."
      end
      redirect_to bulk_resolve_form_reconcile_details_path(reconcile_id: @reconcile_detail.reconcile_id, state: ReconcileDetail::PENDING)
  end

 def refreshed_reconcile_details
      relations_to_preload = {reconcilable: [:contract, {rating_rule: :lane}, :charge_line_items, :invoice,
                                            :outsourced_from_lr, :provided_service_option,
                                            :transport_order_extension]}
      _state = params[:state] == "both" ? ["pending","in_progress"] : params[:state]
      @reconcile_details = @reconcile.reconcile_details.where(state: _state).preload(relations_to_preload).paginate(page: params[:page],  per_page: 500)
      @state = params[:state]
      render json: { html: render_to_string(partial: 'reconcile_details') }
  end

	def reconciliation_charge_details
	   render_facebox_block
	end

  def reprocess_errored_reconcile_details
    if @reconcile.reprocess_errored_data
      flash[:success] = 'Reprocess of error may take some time, please comeback later.'
    else
      flash[:error]   = 'Unable to reprocess error.'
    end
    redirect_to reconcile_details_path(reconcile_id: @reconcile.id, state: ReconcileDetail::ERROR)
  end

	private

	def set_invoice_type
		return @invoice_type = @reconcile.invoice_type if @reconcile.present?
    if params[:type].present? && params[:type] == CUSTOMER
      @invoice_type = CUSTOMER
    else
      @invoice_type = VENDOR
    end
  end

 	def get_reconcile
 		return @reconcile = @reconcile_detail.reconcile if @reconcile_detail.present?
  	if params[:reconcile_id].present?
  		@reconcile = Reconciliation.find_by_id(params[:reconcile_id])
  	else
  		flash[:error] = "No such Reconciliation found."
      redirect_to reconciliations_path
  	end
  end

  def get_reconcile_detail
  	if params[:id].present?
  		@reconcile_detail = ReconcileDetail.find_by_id(params[:id])
  		@reconcilable = @reconcile_detail.try(:reconcilable)
  	else
  		flash[:error] = "No such Reconcile Detail found."
      redirect_to reconcile_details_path
  	end
  end
end
