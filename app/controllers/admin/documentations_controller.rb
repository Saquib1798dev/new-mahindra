class Admin::DocumentationsController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_misc

  def index
    @documentations = Documentation.all.paginate :page => params[:page]
  end

  def new
    @documentation = Documentation.new
    render_facebox_block
  end

  def create
    @documentation = Documentation.new(params[:documentation])
    if @documentation.save
      flash[:notice] = "Successfully created new documentation config."
      redirect_to admin_documentations_path
    else
      render :action => 'new'
    end
  end

  def edit
    @documentation = Documentation.find(params[:id])
    render_facebox_block
  end

  def update
    @documentation = Documentation.find(params[:id])
    if @documentation.update_attributes(params[:documentation])
      flash[:notice] = "Successfully updated documentation"
      redirect_to admin_documentations_path
    else
      render :action => 'edit'
    end
  end

  private
  def set_second_level_menu_to_misc
    @show_second_level_menu = true
    @selected_nav_link = 'admin/misc'
  end
end
