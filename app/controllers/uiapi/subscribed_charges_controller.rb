class Uiapi::SubscribedChargesController < Uiapi::UiapisController
		before_action :only => [:index, :create, :destroy] {|c| c.authorize_filter(:edit_procurement_service_order_charges, :edit_service_order_charges)}
    before_action :get_subscribable
    SUBSCRIBABLE_MODELS = ['service','provided_service', 'provided_supplementary_service']

  def index
    @subscribed_charges = @service.subscribed_charges.sort_by {|c| RatingRule.charge_types[c.charge_type].try(:[], :description).to_s}
    tag =  @service.transportation_service? ? RatingRule::RATING_TAG_LR : RatingRule::RATING_TAG_SO 
    unsubscribed_charge_types = RatingRule.charge_types_for_tag(tag) - @subscribed_charges.collect {|c| c.charge_type}
    @unsubscribed_charges = RatingRule.charge_types.select{|k,v| unsubscribed_charge_types.include?(k)}.sort_by{|k, v| v[:description].to_s}  
    respond_to do |format|
    	format.json  { render :json => {:subscribed_charges => @subscribed_charges.map{|sc| {subscribed_charge: {id: sc.id, charge_type: sc.charge_type, penalty: RatingRule.charge_types[sc.charge_type].try(:[], :penalty) } } }, 
                                  :unsubscribed_charges => @unsubscribed_charges } }
    end     
  end    

  def create
  	if params[:charges].nil? 
      format.json { render json: { exception: { message: "Please select any charge" } }, status: :unprocessable_entity }
    else
      dataset = []
      params[:charges].each do |ch|
      dataset.push({"charge_type" => ch})      
      end
      @service.subscribed_charges.create(dataset)
      respond_to do |format|
      	if @service.save
      		format.json {render json: {response: {message: "Successfully added charges to service."} }, status: :created }
      	else
       	 format.json { render json: { exception: { message: "Selected charges not added to service" } }, status: :unprocessable_entity }
      	end 
      end 
    end      
  end

  def destroy
  	@subscribed_charge = SubscribedCharge.find(params[:id])
  	respond_to do |format|
   		if @subscribed_charge.destroy
    		format.json {render json: {response: {message: "Successfully removed charge from selected service."} } }
   		else
     		format.json { render json: { exception: { message: "Could not remove this charge from service." } }, status: :unprocessable_entity }
    	end
  	end
  end
    
  protected
    
  def get_subscribable
   	@service = nil
    service_type = params[:service_type]
    if SUBSCRIBABLE_MODELS.include?(service_type)
      service_id = params[:service].to_i
      model = service_type.camelize
      @service = case model
      when "Service" then current_user.is_tt? ? model.find(service_id) : nil
      when "ProvidedService" then current_company.provided_services.find_by_id(service_id)
  	  when "ProvidedSupplementaryService" then current_company.provided_supplementary_services.find_by_id(service_id)
  	  else nil
     	end
   	end
   	if @service.blank?
   		respond_to do |format|
      	format.json { render json: { exception: { message: "Service not found" } }, status: :unprocessable_entity }
    	end
    end
  end         
end