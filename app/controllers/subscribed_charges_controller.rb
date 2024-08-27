class SubscribedChargesController < DesktopController
    before_filter :management_login_required
    before_filter :get_subscribable
    SUBSCRIBABLE_MODELS = ['service','provided_service']

    def index
        @subscribed_charges = @service.subscribed_charges.sort_by {|c| RatingRule.charge_types[c.charge_type].try(:[], :description).to_s}
        tag =  @service.transportation_service? ? RatingRule::RATING_TAG_LR : RatingRule::RATING_TAG_SO 
        unsubscribed_charge_types = RatingRule.charge_types_for_tag(tag) - @subscribed_charges.collect {|c| c.charge_type}
        @unsubscribed_charges = RatingRule.charge_types.select{|k,v| unsubscribed_charge_types.include?(k)}.sort_by{|k, v| v[:description].to_s}       
    end    

    def create
        if params[:charges].nil? 
            flash[:error] = "Please select any charge"
            redirect_to :back
        else
            dataset = []
            params[:charges].each do |ch|
                dataset.push({"charge_type" => ch})      
            end
            @service.subscribed_charges.create(dataset)
            if @service.save
                flash[:notice] = "Successfully added charges to service."
                redirect_to :back
            else
                flash[:error] = "Selected charges not added to service."
                redirect_to :back
            end  
        end      
    end

    def destroy
        @subscribed_charge = SubscribedCharge.find(params[:id])
        @subscribed_charge.destroy
        flash[:notice] = "Successfully destroyed charge from selected service."
        redirect_to :back
    end
    
    protected
    
    def get_subscribable
        @service = nil
        service_type = params[:service_type]
        if SUBSCRIBABLE_MODELS.include?(service_type)
            service_id = params[:service].to_i
            model = eval service_type.camelize
            @service = case model.name
            when "Service" then current_user.is_tt? ? model.find(service_id) : nil
            when "ProvidedService" then current_company.provided_services.find_by_id(service_id)
            else nil
            end
        end

        if @service.blank?
            flash[:error] = "Sorry, it's not a valid url."
            redirect_back_or_default('/') 
        end
    end         
end
