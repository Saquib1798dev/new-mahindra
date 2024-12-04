class Uiapi::SupplementaryServicesController < Uiapi::UiapisController
  before_action :management_or_manage_permission
  before_action :get_company_details
  before_action :get_available_supplementary_services, only: [:get_supplementary_services]

  def show
    @provided_supplementary_service = @service_provider.provided_supplementary_services.find_by_id(params[:id])
    if @provided_supplementary_service.present?
      respond_to do |format|
        format.json {render json: @provided_supplementary_service}
      end
    else
      format.json{render json: {exception:@provided_supplementary_service.errors.full_messages } , status: :unprocessable_entity}
    end

  end

  def get_supplementary_services

    all_services = []
    @all_available_services.each do |providedservice|
      service = providedservice.as_json(only: [:id, :service_id, :provided_to_customer, :billed_to_customer, :provided_by_vendor, :billed_by_vendor,
                                               :default_tds_percentage_id, :is_credit_debit_note_service,
                                                :label_for_ref_1, :label_for_ref_2, :label_for_ref_3, :label_for_ref_4, :label_for_ref_5, 
                                                :applicable_date_mandatory,
                                                :complete_on_create, :is_inter_branch],
                                         root: false)
      service[:service_category] = providedservice.try(:service).try(:service_category).try(:name)
      if providedservice.should_be_saved_in_db
        service[:subscribed] = true
        sopt = providedservice.try(:provided_service_options).first
        sopt.custom_name = sopt&.short_name if sopt.present? && sopt&.custom_name.blank? #initally have the short name as customm name
        service[:service_options]  = sopt
        service[:name] = sopt&.custom_name
        service[:is_disabled] = sopt&.is_disabled
      else
        service[:subscribed] = false
        sopt = providedservice.try(:service).try(:default_service_option) if providedservice.service.default_service_option.present?   #what if this is not defined?
        sopt.name = Service.find_by_id(providedservice.service_id).try(:name) if sopt.present?
        service[:service_options] = sopt
        service[:name] = sopt&.name
        service[:is_disabled] = false
      end
      all_services.push(service)
    end
    respond_to do |format|
      format.json {render json: all_services}
    end
  end

  def create_available_provided_supplementary_services
    
    if @partner.present?
      company_providing_service = @partner
    else
      company_providing_service = current_company
    end
    if company_providing_service.is_a?(ServiceProvider)
      @supplementary_service = @service_provider&.provided_supplementary_services.new(params[:service])
      existing_names = company_providing_service&.provided_supplementary_service_options&.includes(service_option:[:service])&.map(&:name)
    else 
      @supplementary_service = @shipper&.subscribed_supplementary_services.new(params[:service])
      existing_names = company_providing_service&.subscribed_supplementary_service_options&.includes(service_option:[:service])&.map(&:name)
    end
    SupplementaryServiceOrder.transaction do 
      if params[:service][:should_be_saved_in_db]
        if existing_names.present? && existing_names.include?(params[:service_option][:custom_name]) 
          respond_to do |format|
            format.json  {render json: {exception: {message: "A service with this name already exists"}}, status: :unprocessable_entity}
          end
          return
        end
        pso = @supplementary_service.provided_service_options.build(:service_option_id => @supplementary_service.try(:service).try(:default_service_option).try(:id))
        pso.custom_name = params[:service_option][:custom_name] if params[:service_option][:custom_name].present?
        respond_to do|format|
          if @supplementary_service.save!
            format.json {render json: @supplementary_service, status: :created}
          else
            format.json {render json: {exception: (@supplementary_service.errors.full_messages+pso.errors.full_messages).join(',') }, status: :unprocessable_entity }
          end
        end
      end
    end
  end

  def get_tds_percentage_list
    tds_percentage_list =  CategoryCode.tds_percentage_list(false, current_company.try(:shipx_customer), false, true)
    tds_percentage_list = tds_percentage_list.map{|tp| {company: {id: tp[1], name: tp[0]} }}
    if tds_percentage_list.present?
       render json: {tds_percentage_list: tds_percentage_list}
    else
       render json: {tds_percentage_list: []}
    end
  end


  def update
    if @partner.present?
      company_providing_service = @partner 
    else
      company_providing_service = current_company
    end
    if company_providing_service.is_a?(ServiceProvider)
      @supplementary_service = @service_provider&.provided_supplementary_services.find(params[:id])
    else 
      @supplementary_service = @shipper&.subscribed_supplementary_services.find(params[:id])
    end
    pso = @supplementary_service&.provided_service_options&.find_by_service_option_id(params[:service_option][:id]) if params[:service_option].present?
    respond_to do |format|
      if @supplementary_service.present? && pso.present?
        if @supplementary_service.update_attributes(params[:service]) && pso.update_attributes(:custom_name=>params[:service_option][:custom_name],:is_disabled=>params[:service_option][:is_disabled])
          format.json{render json: {message: "updated"}, status: 200 }
        else
          format.json {render json: {exception: (@supplementary_service.errors.full_messages + pso.errors.full_messages).join(',')  }, status: :unprocessable_entity }
        end
      else
        format.json {render json: {exception: {message: "Couldnt process request"}  }, status: :unprocessable_entity }
      end
    end
  end

  
  private

  def get_company_details
    @partner = Company.find_by_id(params[:partner_id]) if params[:partner_id].present?
    @customer = params[:is_customer].present? && params[:is_customer] == "true" ? true : false
    @vendor = params[:is_vendor].present? && params[:is_vendor] == "true" ? true : false
    if @partner.present?
      @service_provider = @partner if @vendor
      @shipper = @partner if @customer
    else
      @service_provider = current_company if current_company.is_a?(ServiceProvider)
      @shipper = current_company if current_company.is_a?(Shipper)
    end
  end
  
  def get_available_supplementary_services
    raise APIError.new(message: "Unable to determine service provider or shipper", status: APIError::RecordInvalid, code: "API00052") unless @service_provider.present? || @shipper.present?
    if @service_provider.present?
      if @vendor
        @service_provider.build_available_vendor_provided_supplementary_services(current_company.id)
      else
        @service_provider.build_available_provided_supplementary_services
      end
      @all_available_services = @service_provider.provided_supplementary_services
    elsif @shipper.present?
      if @customer
        @shipper.build_available_customer_subscribed_supplementary_services(current_company.id)
      else
        @shipper.build_available_subscribed_supplementary_services
      end
      @all_available_services = @shipper.subscribed_supplementary_services
    end
  end
   

end

