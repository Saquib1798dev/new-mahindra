class Uiapi::LocationSizeCodesController < DesktopController
  before_action :management_or_manage_permission
  before_action :has_permission

  def index
    @location_size_codes = @facility.location_size_codes.sort_by(&:name)
    respond_to do |format|
      format.json {render json: @location_size_codes}
    end
  end

  private 
  def has_permission
    @location_size_code = LocationSizeCode.find_by_id(params[:id]) if params[:id].present?
    @facility = @location_size_codes.facility if @location_size_code.present?
    # If  id is passed, facility id is simply ignored.
    @facility = Facility.find_by_id(params[:facility_id]) if !@location_size_code.present? && params[:facility_id].present?

    unless @facility.present?
      raise ActiveRecord::RecordNotFound
    end
    unless @facility.company_id == current_company.id || current_company.primary_customer?(@facility.company_id)
      raise ActiveRecord::RecordNotFound
    end
  end
end

