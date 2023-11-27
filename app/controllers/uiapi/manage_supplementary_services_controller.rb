class Uiapi::ManageSupplementaryServicesController < Uiapi::UiapisController
  before_filter :management_or_manage_permission
  before_filter :can_manage_supplementary_service_for_company
  

  def show 
    @company = Company.find_by_id(@company_id)
    respond_to do |format|
      format.json {render json: @company}
    end
  end

  private

  def can_manage_supplementary_service_for_company
    @company_id = params[:id].to_i if params[:id].present? #adding the to_i becasuse check is happening between a whole number and string
    if @company_id.present?
      if !(current_company.id == @company_id || current_company.primary_customer?(@company_id) || current_company.vendor?(@company_id))
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(dashboard_path)
      end
    else
        @company_id = current_company.id
    end

  end

end

