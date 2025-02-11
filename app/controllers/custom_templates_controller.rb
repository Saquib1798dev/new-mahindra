class CustomTemplatesController < DesktopController

  before_action :management_login_required
  before_action :has_permission,  :only => [:edit, :create, :update, :destroy, :index] 
  before_action :update_params, :only => [:update]
  before_action :set_form_params,  :only => [:edit, :new, :update_template_sub_types, :create, :update, :update_master_template ]
  before_action :get_companies_list, :only =>[:new, :update_companies_names, :create, :edit, :update] 

  # GET /custom_templates/
  def index
    @show_expired = params[:show_expired].nil? ? false : params[:show_expired] == "true"
    if @show_expired
      @custom_templates = current_company.find_custom_templates(true, true, true, true).sort_by{|k| k.updated_at.presence || k.created_at}.reverse
    else 
      @custom_templates = current_company.find_custom_templates(true, true, true, false).sort_by{|k| k.updated_at.presence || k.created_at}.reverse
    end 
    respond_to do |format|
      format.html # index.html.erb
      format.json { render json: @custom_templates }
    end
  end

  def show
    @custom_template = CustomTemplate.find(params[:id])
    respond_to do |format|
      format.html # show.html.erb
    end
  end

  def update_companies_names
    respond_to do |format|
      format.js { render :layout => false }
    end
  end

  def update_template_sub_types
    respond_to do |format|
      format.js { render   :layout => false }
    end
  end 

  def update_master_template
    respond_to do |format|
      format.js { render :layout => false }
    end
  end

  def new
    @custom_template = CustomTemplate.new
    respond_to do |format|
      format.html # new.html.erb
    end
  end

  # GET /custom_templates/1/edit
  def edit
    @custom_template = CustomTemplate.find(params[:id])
    @company_name = Company.find(@custom_template.company_id).name
  end

  # POST /custom_templates/
  def create
    respond_to do |format|
      if @custom_template.save
        format.html { redirect_to custom_templates_path, notice: 'Custom template was successfully created.' }
      else
        format.html { render action: "new" }
      end
    end
  end

  # PUT /custom_templates/1
  def update
    respond_to do |format|
      if @custom_template.update_attributes(@updated_params[:custom_template])
        format.html { redirect_to custom_templates_path, notice: 'Custom template was successfully updated.' }
      else
        format.html { render action: "edit" }
      end
    end
  end

  # DELETE /custom_templates/1
  # DELETE /custom_templates/1.json
  def destroy
    @custom_template = CustomTemplate.find(params[:id])
    @custom_template.destroy

    respond_to do |format|
      format.html { redirect_to custom_templates_url }
    end
  end



  private 
  
  def update_params
    @updated_params = params.dup
    [:company_name, :template_type, :template_name].each { |a| @updated_params[:custom_template].delete(a) }
    logger.info("Update params after deleting not allowed params if present " + @updated_params.to_s) 
  end

  def has_permission
    if params[:id].present? 
      logger.info("probably edit, update  or delete")
      @custom_template = CustomTemplate.find(params[:id])
    elsif params[:custom_template].present?
      logger.info("Probably  create")
      @custom_template = CustomTemplate.new(params[:custom_template])
    else 
      logger.info("Didn't find id or custom_template in parameters.")
      return false
    end 

    @all_companies_ids = current_company.primary_customer_ids + current_company.vendor_ids + [current_company.id]
    if !@all_companies_ids.include?(@custom_template.company_id)
      logger.info ("Trying to create /update / delete custom template for id: " + @custom_template.company_id.to_s)
      logger.info( "allowed_companies: " + @all_companies_ids.to_s)
      flash[:notice] = 'Not Authorized'
      redirect_back_or_default (custom_templates_url)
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
  
  def set_form_params
    @template_types = TemplateHelper.template_types
    @template_type_selected = params[:template_type].present? ? params[:template_type] : @template_types.first 
    @template_sub_types = TemplateHelper.template_names(@template_type_selected)
    @template_sub_type_selected = params[:template_sub_type].present? ? params[:template_sub_type] :  @template_sub_types.first
    @template_format_names = TemplateHelper.template_format_names(@template_sub_type_selected, current_company, select_option = true)
   
    if @custom_template.present?
      @template_masters = TemplateMaster.where(:template_type => @custom_template.template_type, :template_name => @custom_template.template_name)
      @custom_file_name = @custom_template.custom_file_name || params[:custom_file_name]
      template_master_selected = @custom_template.template_master_id || params[:template_master_id]
    else
      @template_masters = TemplateMaster.where(:template_type => @template_type_selected, :template_name => @template_sub_type_selected)
      @custom_file_name = params[:custom_file_name]
      template_master_selected = params[:template_master_id]
    end
    @template_masters_list = @template_masters.map{ |t| [t.name, t.id] }
    @template_master_selected = TemplateMaster.find(template_master_selected || @template_masters.first.id ) if @template_masters.present?
  end
end
