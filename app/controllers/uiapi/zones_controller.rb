class Uiapi::ZonesController < Uiapi::UiapisController
  before_action :management_or_manage_permission
  before_action :has_permission

  def index
    @zones = @facility.zones.sort_by(&:zone)
    respond_to do |format|
      format.json {render json: @zones}
    end
  end

  def create
    @zone = @facility.zones.build(params[:zone])
    respond_to do |format|
      if @zone.save
        format.json {render json: @zone, status: :created, location: @zone}
      else
        format.json {render json: @zone.errors, status: :unprocessable_entity }
      end
    end
  end

  private
  def has_permission
    @zone = Zone.find_by_id(params[:id]) if params[:id].present?
    @facility = @zone.facility if @zone.present?
    # If (zone) id is passed, facility id is simply ignored.
    @facility = Facility.find_by_id(params[:facility_id]) if !@zone.present? && params[:facility_id].present?
    @facility = Facility.find_by_id(params[:zone][:facility_id]) if !@facility.present? && params[:zone].present? # One more chance
    unless @facility.present?
      raise ActiveRecord::RecordNotFound
    end
    unless @facility.company_id == current_company.id || current_company.primary_customer?(@facility.company_id)
      raise ActiveRecord::RecordNotFound # Give same error as record not found. Intentional.
    end
  end


end
