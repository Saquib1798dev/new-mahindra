class Admin::CategoryCodesController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_misc
  before_action :get_shipx_customers, :only => [:new, :create, :edit, :update]
  before_action :set_category_code_types, :only => [:new, :create, :edit, :update, :show]

  def index
    @category_codes = CategoryCode.includes(:company).all
  end
  
  def show
    @category_code = CategoryCode.find(params[:id])
  end
  
  def new
    @category_code = CategoryCode.new
    render_facebox_block
  end
  
  def create
    @category_code = CategoryCode.new(params[:category_code])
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
        redirect_to admin_category_codes_path
      else
        render :action => 'new'
      end
    end
  end
  
  def edit
    @category_code = CategoryCode.find(params[:id])
    render_facebox_block
  end
  
  def update
    @category_code = CategoryCode.find(params[:id])
    company_ref_data = params[:data]
    CategoryCode.transaction do
      if @category_code.update_attributes(params[:category_code])
        if company_ref_data.present?
          unless update_company_ref(@category_code, current_company_id, company_ref_data)
            flash[:warning] = company_ref.errors.full_messages.join(", ").presence || "Unable to Save"
            render :action => "edit"
            return 
          end
        end
        flash[:notice] = "Successfully updated category code."
        redirect_to admin_category_codes_path
      elsif company_ref_data.present?
        if update_company_ref(@category_code, current_company_id, company_ref_data)
          flash[:notice] = "Successfully updated category code"
          redirect_to admin_category_codes_path
        else
          render :action => 'edit'
        end
      else
        flash[:notice] = "Nothing to Update"
        redirect :action => "edit"
    end
  end
end

  def destroy
    @category_code = CategoryCode.find(params[:id])
    @category_code.destroy
    flash[:notice] = "Successfully destroyed category code."
    redirect_to admin_category_codes_url
  end

  def update_references 
    @category_code_type = CategoryCodeType.where(:category => params[:category]).first
    @category_code = CategoryCode.find(params[:id]) if params[:id].present?
    @company_id = @category_code_type&.managed_by_shipx_customer? && params[:company_id].present? ? params[:company_id] : nil
    @category_code = CategoryCode.new(category: @category_code_type.category, company_id:  @company_id) unless @category_code.present?
    @company_ref_with_config = @category_code.company_ref_with_config(current_user.company_id)
    render :layout => false
  end

  private
  def set_second_level_menu_to_misc
    @show_second_level_menu = true
    @selected_nav_link = 'admin/misc'
  end

  def set_category_code_types 
    @category_code_types_list = CategoryCodeType.all.map {|c| [c.category.titleize, c.category]}
    @category_code_type = params[:id].present? ? CategoryCodeType.where(:category => CategoryCode.find(params[:id]).category).first : CategoryCodeType.first
    logger.info("================== category code type  is " + @category_code_type.category )
  end

  def get_shipx_customers
    @shipx_customers_list =  ShipxCustomer.shipx_customers.map{|cust| [cust.name, cust.id]}.uniq.sort.unshift(['SYSTEM', nil])
  end

  def update_company_ref(category_code, company_id, data)
    company_ref = category_code.company_ref(company_id)
    company_ref = category_code.build_company_ref(company_id) unless company_ref.present?
    company_ref.data = data.to_h
    company_ref.save
  end
end
