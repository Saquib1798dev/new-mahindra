class AdditionalRefsController < DesktopController

  before_action :get_additional_referenceable, only: [:edit_ref, :update_ref]
  before_action :get_additional_display_name, only: [:edit_ref, :update_ref]

  def edit_ref
    @additional_ref_with_config = @referenceable.additional_ref_with_config
    render_facebox_block
  end

  def update_ref
    data = params[:data].to_h
    additional_ref = @referenceable.additional_ref
    additional_ref = @referenceable.build_additional_ref_for_company unless additional_ref.present?
    additional_ref.data = data
    additional_ref.current_user_id = current_user.try(:id)
    respond_to do |format|
      if additional_ref.save
        flash[:notice] = "Successfully updated references"
        redirect_to params[:return_url].present? ? params[:return_url] : request.referer
        return
      else
        flash[:error] = additional_ref.errors.full_messages.join(',').presence || "Unable to Save"
        @additional_ref_with_config = @referenceable.additional_ref_with_config
        format.html { render action: "edit_ref" }
      end
    end
  end


  private 

  def get_additional_referenceable
    @referenceable_id = params[:referenceable_id]
    @referenceable_type = params[:referenceable_type]
    @referenceable = @referenceable_type&.constantize&.find(@referenceable_id)
    
    _is_current_user_has_access = current_user.has_access?(@referenceable)
    _is_current_user_has_access = current_user.has_access?(@referenceable.outsourced_lr) if _is_current_user_has_access.blank? && @referenceable.respond_to?(:outsourced_lr)

    if !@referenceable.present? || !_is_current_user_has_access || !@referenceable.can_user_manage_additional_ref?(current_user)
      flash[:error] = 'Not Authorized'
      redirect_back_or_default(dashboard_url)
    end
  end

  def get_additional_display_name
    @additional_display_name = case  @referenceable
    when TransportOrder then @referenceable.transport_order_reference
    when DepsIncident then @referenceable.deps_number
    when ConsignmentInvoice then "Product Invoice# #{@referenceable.invoice_number}"
    when Invoice then "Invoice# #{@referenceable.display_invoice_number}"
    when Quote then "Quote# #{@referenceable.number}"
    when ReconcileDetail then "Reconcilable# #{@referenceable.reconcilable_number}"
    when LrContent then "Product# #{@referenceable.product_name}"
    when Contract then "Contract Name# #{@referenceable.name}"
    when Vehicle then "Vehicle# #{@referenceable.registration_number}"
    end
  end

end
