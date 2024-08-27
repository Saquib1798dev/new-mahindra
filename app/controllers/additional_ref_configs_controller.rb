class AdditionalRefConfigsController < DesktopController

  before_action :only => [:show, :index, :update, :create, :edit, :new] {|c| c.authorize_filter(:manage_additional_reference_config) }
  before_action :get_companies_list, :only =>[:new, :update_companies_names, :create, :edit, :update]
  before_action :has_permission,  :only => [:edit, :create, :update, :destroy]

  def index
    @additional_ref_configs = current_company.managed_additional_ref_configs
    respond_to do |format|
      format.html # index.html.erb
    end
  end

#  def show
#    @additional_ref_config = AdditionalRefConfig.find(params[:id])
#    respond_to do |format|
#      format.html # show.html.erb
#    end
#  end

  def update_companies_names
    respond_to do |format|
      format.js { render :layout => false }
    end
  end

  def new
    @additional_ref_config = AdditionalRefConfig.new
    @additional_ref_config.additional_attributes = {}
    respond_to do |format|
      format.html # new.html.erb
    end
  end

  # GET /additional_ref_configs/1/edit
  def edit
  end

  # POST /additional_ref_configs/
  def create
    @additional_ref_config.additional_attributes[AdditionalRefConfig::FEILD_SELECT_REF_CAT_CODE] = nil unless @additional_ref_config.additional_attributes[AdditionalRefConfig::FIELD_REF_TYPE] == AdditionalRefConfig::SUPPORTED_TYPE_SELECT
    respond_to do |format|
      if @additional_ref_config.save
        format.html { redirect_to additional_ref_configs_path, notice: 'Additional Ref was successfully created.' }
      else
        format.html { render action: "new" }
      end
    end
  end

  # PUT /additional_ref_configs/1
  def update
    params[:additional_ref_config][:additional_attributes][AdditionalRefConfig::FEILD_SELECT_REF_CAT_CODE] = nil if  params[:additional_ref_config].present? && params[:additional_ref_config][:additional_attributes].present? && params[:additional_ref_config][:additional_attributes][AdditionalRefConfig::FIELD_REF_TYPE] != AdditionalRefConfig::SUPPORTED_TYPE_SELECT 
    respond_to do |format|
      if @additional_ref_config.update_attributes(params[:additional_ref_config])
        format.html { redirect_to additional_ref_configs_path, notice: 'Additional Ref was successfully updated.' }
      else
        format.html { render action: "edit" }
      end
    end
  end

  # DELETE /additional_ref_configs/1
  # DELETE /additional_ref_configs/1.json
  def destroy
    @additional_ref_config = AdditionalRefConfig.find(params[:id])
    @additional_ref_config.destroy

    respond_to do |format|
      format.html { redirect_to additional_ref_configs_url }
    end
  end



  private 
  
  def has_permission
    if params[:id].present? 
      logger.info("probably edit, update  or delete")
      @additional_ref_config = AdditionalRefConfig.find(params[:id])
    elsif params[:additional_ref_config].present?
      logger.info("Probably  create")
      @additional_ref_config = AdditionalRefConfig.new(params[:additional_ref_config])
      @additional_ref_config.shipx_customer_id = current_company_id
    else 
      logger.info("Didn't find id or additional_ref_config in parameters.")
      return false
    end 

    @all_companies_ids = current_company.primary_customer_ids + current_company.vendor_ids + [current_company.id]
    if @additional_ref_config.shipx_customer_id != current_company_id || !@all_companies_ids.include?(@additional_ref_config.company_id)
      logger.info ("Trying to create /update / delete custom template for id: " + @additional_ref_config.company_id.to_s)
      logger.info( "allowed_companies: " + @all_companies_ids.to_s)
      flash[:notice] = 'Not Authorized'
      redirect_back_or_default (additional_ref_configs_url)
    end
  end 
 
  def get_companies_list
    @company_type = params[:company_type].nil? ? "self" : params[:company_type]
    @companies_list = if @company_type == "customers"
                        current_company.primary_customers.map {|c| [c.name, c.id]}.sort
                      elsif @company_type == "vendors"
                        current_company.vendors.map {|c| [c.name, c.id] }.sort
                      else
                        [[current_company.name, current_company.id]]
                      end
  end
  
end
