class Admin::ExtensionsController < DesktopController

  before_action :admin_login_required

  def index
    @extensions = Extension.all.paginate :page => params[:page]
  end
  
  def show
    @extension = Extension.find(params[:id])
  end
  
  def new
    @extension = Extension.new
    render_facebox_block
  end
  
  def create
    @extension = Extension.new(params[:extension])
    if @extension.save
      flash[:notice] = "Successfully created extension."
      redirect_to admin_extensions_path
    else
      render :action => 'new'
    end
  end
  
  def edit
    @extension = Extension.find(params[:id])
    render_facebox_block
  end
  
  def update
    @extension = Extension.find(params[:id])
    if @extension.update_attributes(params[:extension])
      flash[:notice] = "Successfully updated extension."
      redirect_to admin_extensions_path
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @extension = Extension.find(params[:id])
    @extension.destroy
    flash[:notice] = "Successfully destroyed category code."
    redirect_to admin_extensions_path
  end

end