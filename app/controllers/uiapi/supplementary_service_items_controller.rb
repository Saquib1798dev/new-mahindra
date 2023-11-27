class Uiapi::SupplementaryServiceItemsController < Uiapi::UiapisController
	before_filter :management_or_manage_permission
	before_filter :get_provided_service, except: [:get_service_item_units]
   
def index
	   @service_items = @provided_service.service_items.sort_by(&:name) if @provided_service.present?
    respond_to do |format|
      format.json {render json: @service_items}
    end
end
def show
    @service_item = @provided_service.service_items.find(params[:id])
    respond_to do |format|
      format.json {render json: @service_item}
    end
end
def get_service_item_units
     @company = Company.find(params[:company_id])
    respond_to do |format|
       format.json{render json: SupplementaryServiceOrderLine.supplementary_service_unit_types(@company)}
    end
end

def create
    
    @service_item = @provided_service.service_items.build(params[:service_item])
    
    respond_to do |format|
      if @service_item.save
        format.json {render json: @service_item, status: :created}
      else
        format.json {render json: {exception: @service_item.errors.full_messages }, status: :unprocessable_entity }
      end
    end
end

def update
   @service_item = @provided_service.service_items.find(params[:id])
    respond_to do |format|
      if @service_item.update_attributes(params[:service_item])
        format.json{render json: {message: "updated"}, status: 200 }
      else
        format.json {render json: {exception: @service_item.errors.full_messages }, status: :unprocessable_entity }
      end
    end
end

private
  def get_provided_service
    @provided_service = ProvidedService.find_by_id(params[:provided_service_id]) if params[:provided_service_id].present?
    if !@provided_service.present? && params[:company_id].present?
      @company = Company.find_by_id(params[:company_id]) 
      if @company.is_a?(ServiceProvider)
        @provided_service = ServiceProvider.provided_services.find_by_id(params[:provided_service_id])
      else
        @provided_service = Shipper.subscribed_services.find_by_id(params[:provided_service_id])
      end
    end
   unless @provided_service.present?
      # We will end here if we do not have either of legitimate (provided_service_id) id or company id in request
      raise ActiveRecord::RecordNotFound
    end
   
  end
end