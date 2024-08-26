class Partners::InvoiceFacilityGroupsController < Partners::RelationshipsController
  before_action :management_login_required
  before_action :set_partner
  before_action :set_company_relation
  before_action :set_invoice_facility_group, only: [:edit, :update, :destroy]

  def new
    @invoice_facility_group = @cr.invoice_facility_groups.build
  end

  def edit
  end

  def create
    @invoice_facility_group = @cr.invoice_facility_groups.build(params[:invoice_facility_group])
    if @invoice_facility_group.save
      redirect_to edit_partner_path(@cr.customer, partner_type: @partner_type)
    else
      render "new"
    end
  end

  def update
    if @invoice_facility_group.update_attributes(params[:invoice_facility_group])
      redirect_to edit_partner_path(@cr.customer, partner_type: @partner_type)
    else
      render "edit"
    end
  end

  def destroy
    @invoice_facility_group.destroy
    redirect_to edit_partner_path(@cr.customer, partner_type: @partner_type)
  end

  protected

  def set_company_relation
    (@cr = customer? ? @current_company.customer_relationships.find(params[:partner_id]) : @current_company.vendor_relationships.find(params[:partner_id])) if params[:partner_id].present? && @current_company.present?
  end

  def set_invoice_facility_group
    @invoice_facility_group = @cr.invoice_facility_groups.find(params[:id])
  end
end
