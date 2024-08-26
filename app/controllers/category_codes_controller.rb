class CategoryCodesController < DesktopController
  before_action :management_login_required
  before_action :has_permission,  :only => [:edit, :create, :update, :destroy]
  before_action :set_category_code_types, :only => [:new, :create, :edit, :update, :show]

  def index
    @category_codes = CategoryCode.where(:company_id => ["", nil, current_company.id])
  end
  
  def show
    @category_code = CategoryCode.find(params[:id])
  end
  
  def new
    @category_code = CategoryCode.new
    render_facebox_block
  end
  
  def create
    @category_code.company_id = current_company.id
    company_ref_data = params[:data]
    CategoryCode.transaction do
      if @category_code.save
        if company_ref_data.present?
          unless update_company_ref(@category_code, current_company_id, company_ref_data)
            flash[:error] = company_ref.errors.full_messages.join(',').presence || "Unable to Save"
            render :action => 'new'
            return
          end
        end
        flash[:notice] = "Successfully created category code."
        redirect_to category_codes_path
      else
        render :action => 'new'
      end
    end
  end
  
  def edit
    render_facebox_block
  end
  
  def update
    company_ref_data = params[:data]
    if !@category_code.is_system?
      CategoryCode.transaction do
        if @category_code.update_attributes(params[:category_code])
          if company_ref_data.present?
            unless update_company_ref(@category_code, current_company_id, company_ref_data)
              flash[:error] = company_ref.errors.full_messages.join(',').presence || "Unable to Save"
              render :action => 'edit'
              return
            end
          end
          flash[:notice] = "Successfully updated category code."
          redirect_to category_codes_path
        else
          render :action => 'edit'
        end
      end
    elsif company_ref_data.present?
      if update_company_ref(@category_code, current_company_id, company_ref_data)
        flash[:notice] = "Successfully updated category code."
        redirect_to category_codes_path
      else
        render action: 'edit'
      end
    else
      flash[:notice] = "Nothing to update"
      render action: 'edit'
    end
  end
  
  def destroy
    @category_code.destroy
    flash[:notice] = "Successfully deleted category code."
    redirect_to category_codes_url
  end

  def update_references
    @category_code_type = CategoryCodeType.where(:category => params[:category]).first
    @category_code = CategoryCode.find(params[:id]) if params[:id].present?
    @category_code = CategoryCode.new(category: @category_code_type.category, company_id: current_company_id) unless @category_code.present?
    @company_ref_with_config = @category_code.company_ref_with_config(current_user.company_id)
    render :layout => false
  end

  private

  def set_category_code_types 
    @category_code_types_list = CategoryCodeType.where(:managed_by_shipx_customer => true).all.map {|c| [c.category.titleize, c.category]}
    @category_code_type = params[:id].present? ? CategoryCodeType.where(:category => CategoryCode.find(params[:id]).category).first : CategoryCodeType.first
  end

  def has_permission
    if params[:id].present?
      @category_code = CategoryCode.find(params[:id])
    elsif params[:category_code].present?
      @category_code = CategoryCode.new(params[:category_code])
    else
      return false
    end
    unless @category_code.is_system? || @category_code.new_record? || current_company.id = (@category_code.company_id)
      flash[:notice] = 'Not Authorized'
      redirect_back_or_default (category_codes_url)
    end
  end

  def update_company_ref(category_code, company_id, data)
    company_ref = category_code.company_ref(company_id)
    company_ref = category_code.build_company_ref(company_id) unless company_ref.present?
    if data[:pt_tags].present?
      tags = category_code.update_tags(current_company, data[:pt_tags])
      data[:pt_tags] = tags ? tags : nil
    end
    company_ref.data = data.to_h
    company_ref.save
  end

end
