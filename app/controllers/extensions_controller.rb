class ExtensionsController < ApplicationController
  before_filter :management_or_manage_permission

  def index 
    params[:extension_type] = "Specific" if params[:extension_type].blank?
    @extension_type = params[:extension_type]
    @extensions = current_company.managed_extensions.where(extension_point_type: @extension_type).paginate :page => params[:page]
    respond_to do |format|
      format.html # index.html.erb
      format.json { render json: @extensions }
    end
  end

  def destroy
    @extension = current_company.managed_extensions.find_by_id(params[:id])
    if @extension.present? && @extension.destroy
      flash[:notice] = "Successfully deleted the extension"
    else
      flash[:error] = "Extension could not be deleted"
    end
    redirect_to extensions_path(:extension_type => @extension.extension_point_type)
  end

  def new
    @extension = current_company.managed_extensions.new
    params[:extension_type] = "Specific" if params[:extension_type].blank?
    @extension_point_type = params[:extension_type]
    @extension_point_list =  Extension.extension_points_for_type(@extension_point_type)
    render_facebox_block
  end

  def create
    @extension = current_company.managed_extensions.new(params[:extension])
      if @extension.save
        flash[:success] = "Successfully created extension"
        redirect_to extensions_path(:extension_type => @extension.extension_point_type)
      else
        flash[:error] = @extension.errors.full_messages.to_sentence
        redirect_to extensions_path(:extension_type => @extension.extension_point_type)
      end
  end

  def edit
    @extension = current_company.managed_extensions.find_by_id(params[:id])
    @extension_point_type = @extension.extension_point_type
    @extension_point = @extension.extension_point
    @roles = @extension.eligible_roles
    render_facebox_block
  end

  def update
    @extension = current_company.managed_extensions.find_by_id(params[:id])
      if @extension.update_attributes(params[:extension])
        flash[:notice] = "Successfully updated extension."
        redirect_to extensions_path(:extension_type => @extension.extension_point_type)
      else
        flash[:error] = @extension.errors.full_messages.to_sentence
        redirect_to extensions_path(:extension_type => @extension.extension_point_type)
      end
  end

end
