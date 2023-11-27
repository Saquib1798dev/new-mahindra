# == Schema Information
#
# Table name: freight_charge_revisions
#
#  id             :integer          not null, primary key
#  contract_id    :integer
#  name           :string(255)
#  effective_date :datetime
#  uom            :string(255)      default("Absolute")
#  charge_sign    :string(255)      default("+")
#  charge         :decimal(12, 3)
#  notes          :text
#  creator_id     :integer
#  updater_id     :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#

class FreightChargeRevisionsController < DesktopController
  before_filter :service_provider_login_required
  before_filter :set_contract_type
  before_filter :get_current_company_and_contract
  before_filter :set_second_level_menu_to_service_provider

  def index
    @freight_revisions = @contract.freight_charge_revisions.order('effective_date')
  end
  
  def new
    @freight_revision = @contract.freight_charge_revisions.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    contract_attrs = params[:freight_charge_revision].present? ? params[:freight_charge_revision][:contract_attributes] : {}
    params[:freight_charge_revision].delete_if{|k,v| k == "contract_attributes"}
    @freight_revision = @contract.freight_charge_revisions.build(params[:freight_charge_revision]) if params[:freight_charge_revision].present? && params[:freight_charge_revision]['charge'].present?
    contract_attrs = contract_attrs.present? ? contract_attrs.delete_if{|k,v| k == "id"} : {}
    if @contract.set_fuel_charges(contract_attrs, current_user, params[:task_id])
      flash[:notice] = "Successfully created Freight Revision."
      redirect_to params[:return_url].presence || contract_freight_charge_revisions_path(:contract_id => @contract.id, type: @contract_type)
    else
      render :action => 'new'
    end
  end

  def edit
    @freight_revision = @contract.freight_charge_revisions.find_by_id(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update
    @freight_revision = @contract.freight_charge_revisions.find_by_id(params[:id])
    if @freight_revision.update_attributes(params[:freight_charge_revision])
      flash[:notice] = "Successfully updated Freight Revision."
      redirect_to contract_freight_charge_revisions_path(:contract_id => @contract.id, type: @contract_type)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @freight_revision = @contract.freight_charge_revisions.find_by_id(params[:id])
    if @freight_revision.destroy
      flash[:notice] = "Successfully deleted Freight Revision."
      redirect_to contract_freight_charge_revisions_path(:contract_id => @contract.id, type: @contract_type)
    else
      flash[:error] = @location.errors.full_messages.join("\n")
      redirect_to contract_freight_charge_revisions_path(:contract_id => @contract.id, type: @contract_type)
    end
  end

  def update_contract
    if @contract.update_attributes(params[:contract])
      flash[:notice] = "Successfully updated"
      render json: { success: "Successfully updated" }.as_json
    else
      flash[:notice] = "Unable to update"
      render json: { success: "Unable to update" }.as_json
    end
  end

  private

  def set_second_level_menu_to_service_provider
    @show_second_level_menu = true
    @selected_nav_link      = "service_provider"
  end

  def get_current_company_and_contract
    @current_company = current_company
    @contract = @current_company.find_contract(params[:contract_id].to_i, @contract_type)
  end

  def set_contract_type
    if params[:type].present? && params[:type] == VENDOR
      @contract_type = VENDOR
    elsif params[:type].present? && params[:type] == CUSTOMER
      @contract_type = CUSTOMER
    elsif params[:type].present? && params[:type] == MEDIATOR
      @contract_type = MEDIATOR
    else
      @contract_type = GENERAL_CONTRACT
    end
  end
end
