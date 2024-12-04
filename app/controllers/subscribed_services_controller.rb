class SubscribedServicesController < ApplicationController
	before_action :shipper_login_required, except: [:edit, :update]
  before_action :get_shipper 
  before_action :set_menu_to_settings
  before_action :set_second_level_menu
  before_action :get_service_category 
  before_action :get_provided_service , except: [:index, :new, :create]
  
  def index
    @provided_services = @shipper.subscribed_services_for(@service_category)
  end

  def show
    if @provided_service.ftl_service?
      @truck_categories = @shipper.subscribed_truck_categories
    end
  end

  def new
    @provided_service = @shipper.subscribed_services.build
  end

  def create
    @provided_service = @shipper.subscribed_services.new(params[:provided_service])
    @provided_service.provided_service_options.build(:service_option_id => @provided_service.try(:service).try(:default_service_option).try(:id))
    if @provided_service.save 
      flash[:notice] = "Successfully created service."
      redirect_to shipper_subscribed_services_path(@shipper, @provided_service, :service_category_id => @service_category.id)
    else
      render :action => 'new'
    end
  end

  def edit
     
  end

  def update
    if @provided_service.update_attributes!(params[:provided_service])
      flash[:notice] = "Successfully updated service."
      redirect_to fetch_shipper_services_shipper_path(@shipper, :service_category_id => @service_category.id)
    else
      redirect_to request.referer
    end
  end

  def destroy
    if @provided_service.destroy
      flash[:notice] = "Successfully destroyed provided service."
    else
      flash[:error] = "Unable to destroy provided service."
    end
    redirect_to shipper_subscribed_services_path(@shipper)
  end

  def edit_options
    @provided_service.build_provided_service_options
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def product_list
    @service_products = @provided_service_option.service_products
  end

  def add_products
    @service_product =  @provided_service_option.service_products.new
    render_facebox_block
  end

  def update_products
    @service_product =  @provided_service_option.service_products.new({product_id: params[:service_product].present? && params[:service_product][:product_id].presence })
    if @service_product.save
      flash[:notice] = "Successfully added #{@service_product.try(:product_name)}"
    else
      flash[:error] = "Unable to add #{@service_product.try(:product_name)}"
    end
    redirect_to product_list_shipper_subscribed_service_path(@shipper, @provided_service, :service_category_id => @service_category.id,
                                                                    provided_service_option_id:  @provided_service_option.id)
  end

  def remove_products
    @service_product = @provided_service_option.service_products.find_by_id(params[:service_product_id])
    if @service_product.destroy
      flash[:notice] =  "Successfully removed #{@service_product.try(:product_name)}"
    else
      flash[:error] = "Unable to remove #{@service_product.try(:product_name)}"
    end
    redirect_to product_list_shipper_subscribed_service_path(@shipper, @provided_service, :service_category_id => @service_category.id,
                                                                    provided_service_option_id:  @provided_service_option.id)
  end

  private
  def set_second_level_menu
    @show_second_level_menu = true
    action = params[:action]
    if action == "service_provider_list"
      @selected_nav_link = "service_providers"
    else
      @selected_nav_link = "shipper"
    end
  end

  def get_shipper
    @shipper = current_user.employed_by if shipper?
    @shipper = Company.find(params["shipper_id"]) if params["shipper_id"].present? &&  @shipper.blank?
    if @shipper.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default('/')
    end
  end
  
  def get_service_category
    if params[:service_category_id].present?
      service_category = ServiceCategory.find_by_id(params[:service_category_id])
    end
    service_category = ServiceCategory.find_by_name(ServiceCategory::TRANSPORTATION) if service_category.blank?
    @service_category = service_category if @shipper.subscribed_to_service_category?(service_category)
    if @service_category.blank?
      redirect_to_referer_or_default(service_provider_path(@service_provider))
    end
  end

  def get_provided_service
    @provided_service = @shipper.subscribed_services.find_by_id(params[:id])
    if @provided_service.present? && params[:provided_service_option_id].present?
      @provided_service_option = @provided_service.provided_service_options.find_by_id(params[:provided_service_option_id])
    end
  end
end
