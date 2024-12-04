class Admin::CustomReportsController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_misc
  def index
    @custom_reports = CustomReport.all
  end
  
  def show
    @custom_report = CustomReport.find(params[:id])
  end
  
  def new
    @custom_report = CustomReport.new
    render_facebox_block
  end
  
  def create
    @custom_report = CustomReport.new(params[:custom_report])
    if @custom_report.save
      flash[:notice] = "Successfully created custom report"
      redirect_to admin_custom_reports_path
    else
      render :action => 'new'
    end
  end
  
  def edit
    @custom_report = CustomReport.find(params[:id])
    render_facebox_block
  end
  
  def update
    @custom_report = CustomReport.find(params[:id])
    if @custom_report.update_attributes(params[:custom_report])
      flash[:notice] = "Successfully updated custom report"
      redirect_to admin_custom_reports_path
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @custom_report = CustomReport.find(params[:id])
    @custom_report.destroy
    flash[:notice] = "Successfully deleted category code."
    redirect_to admin_custom_reports_url
  end

  private
  def set_second_level_menu_to_misc
    @show_second_level_menu = true
    @selected_nav_link = 'admin/misc'
  end
end
