class Admin::TemplateMastersController < DesktopController

  before_filter :admin_login_required
  before_filter :set_form_params, :only=> [:new, :edit, :create, :update, :update_template_sub_types]


  def index
    @template_masters = TemplateMaster.all
  end

  def show
    @template_master = TemplateMaster.find(params[:id])
  end


  def edit
    @template_master = TemplateMaster.find(params[:id])
  end

  def update
    @template_master = TemplateMaster.find(params[:id])
    if @template_master.update_attributes(params[:template_master])
        redirect_to admin_template_masters_path, notice: 'Template Master Record was successfully updated.'
    else
        render action: "edit" 
    end
  end 

  def create
    @template_master = TemplateMaster.new(params[:template_master])
    respond_to do |format|
      if @template_master.save
         format.html {redirect_to admin_template_masters_path, notice: 'Template Master was successfully created.'}
      else 
         format.html {render action: "new"}
      end
    end
  end

  def destroy
    @template_master = TemplateMaster.find(params[:id])
    @template_master.destroy

    respond_to do |format|
      format.html { redirect_to admin_template_masters_url }
    end

  end

  def new
    @template_master = TemplateMaster.new
    respond_to do |format|
      format.html {render action: "new"}
    end 
  end

  def update_template_sub_types
    respond_to do |format|
      format.js { render   :layout => false }
    end
  end

private

  def set_form_params
    @template_types = TemplateHelper.template_types
    @template_type_selected = params[:template_type].nil? ? @template_types.first : params[:template_type]
    @template_names = TemplateHelper.template_names(@template_type_selected)
    logger.info("template names are" + @template_names.to_s)
  end
 

end
