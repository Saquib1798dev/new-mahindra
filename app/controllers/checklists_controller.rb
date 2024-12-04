class ChecklistsController < ApplicationController
  before_action :login_required
  before_action :get_facility_pair_and_partner
  before_action :management_or_manage_permission

  def index
    @is_self = @current_company_id == @facility.try(:company).try(:id)
  end

  def new
     @check_list_header = CheckListHeader.where(cl_type: "Customer Onboarding",company_id: current_company_id,status: "Active")
     @facility_checklists = FacilityChecklist.new
  end

  def create
  	@facility_checklists = FacilityChecklist.new(params[:facility_checklist])
  	if @facility_checklists.save
      flash[:notice] = "Successfully associated checklist"
      redirect_to checklists_url(:facility_id => params[:facility_id])
    else
      render :action => 'new'
    end
  end

  def destroy
    @facility_checklists = FacilityChecklist.find(params[:id])
    @facility_checklists.destroy
    flash[:notice] = "Associated checklist removed."
    redirect_to checklists_url(:facility_id => @facility.id)
  end

  def update_list
    @cl_type = params[:cl_type]
    @check_list_header = CheckListHeader.where(cl_type: @cl_type,company_id: current_company_id,status: "Active")
    @checklist=  @check_list_header.map { |s| [s.name, s.id] }
    if @checklist.present?
      render json:  @checklist
    else
      render json: false
    end
  end

  private

  def get_facility_pair_and_partner
    @facility = Facility.find_by_id(params[:facility_id])
    @check_list_header = CheckListHeader.where(company_id: current_company_id,status: "Active")
    @facility_checklists = FacilityChecklist.where(facility_id: @facility.id)
  end
end
