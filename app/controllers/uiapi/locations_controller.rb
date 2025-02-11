class Uiapi::LocationsController < Uiapi::UiapisController
  before_action :management_or_manage_permission
  before_action :has_permission

  def index
    @locations = @facility.locations.sort_by(&:name)
    respond_to do |format|
      format.json {render json: @locations}
    end
  end

  def show
    respond_to do |format|
      format.json {render json: @location}
    end
  end
  def create
    
    @location = @facility.locations.build(params[:location])
    respond_to do |format|
      if @location.save
        format.json {render json: @location, status: :created}
      else
        format.json {render json: @location.errors, status: :unprocessable_entity }
      end
    end
  end
  def destroy
    
    @location = @facility.locations.find(params[:id])
    respond_to do |format|
      if @location.destroy
        
        format.json {render json: {message: "deleted"}, status: 200}
        
      else 
        format.json {render json: @location.errors, status: :unprocessable_entity }
      end
    end
  end

  def update
    @location = @facility.locations.find(params[:id])
    respond_to do |format|
      if @location.update_attributes(params[:location])
        format.json{render json: {message: "updated"}, status: 200 }
      else
        format.json {render json: @location.errors, status: :unprocessable_entity }
      end
    end
  end

  private
  def has_permission
    @location = Location.find_by_id(params[:id]) if params[:id].present?
    @facility = @location.facility if @location.present?
    # If location id is passed, facility_id is simply ignored. 
    @facility = Facility.find_by_id(params[:facility_id]) if !@location.present? &&  params[:facility_id].present? 
    unless @facility.present?
      # We will end here if we do not have either of legitimate (location) id or facility id in request
      raise ActiveRecord::RecordNotFound
    end
    unless @facility.company_id == current_company.id || current_company.primary_customer?(@facility.company_id) 
      # We will end here if we do not have permission to this facility. 
      raise ActiveRecord::RecordNotFound #Why even tell folks that they don't have permission. Just tell we don't have. 
    end
  end
end
