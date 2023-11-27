# == Schema Information
#
# Table name: provided_services
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  service_id          :integer
#  min_units           :decimal(12, 3)
#  max_units           :decimal(12, 3)
#  created_at          :datetime
#  updated_at          :datetime
#  uom                 :string(20)
#  outsourced          :boolean          default(FALSE)
#  service_tax_exempt  :boolean          default(FALSE)
#
# Indexes
#
#  index_provided_services_on_service_provider_id  (service_provider_id)
#

class ProvidedServicesController < DesktopController
  before_filter :management_login_required, :only => [:destroy]
  before_filter :get_service_provider_or_partner
  before_filter :get_service_category
  before_filter :get_provided_service, except: [:index, :new, :create]
  before_filter :set_second_level_menu_to_services_or_vendor

  def index
    @provided_services = @service_provider.provided_services_for(@service_category)
  end

  def show
    if @provided_service.ftl_service?
      @serviced_truck_categories = @service_provider.serviced_truck_categories
    end
  end

  def new
    @provided_service = @service_provider.provided_services.build
  end

  def create
    @provided_service = @service_provider.provided_services.new(params[:provided_service])
    pso = @provided_service.provided_service_options.build(:service_option_id => @provided_service.try(:service).try(:default_service_option).try(:id))
    if current_company.id != @provided_service.service_provider_id
      pso.custom_name = current_company.provided_service_options.detect{|ps| ps.service_option_id == @provided_service.service.default_service_option.try(:id)}.try(:custom_name)
    end

    if @provided_service.save 
      flash[:notice] = "Successfully created service."
      redirect_to service_provider_provided_service_path(@service_provider, @provided_service, :service_category_id => @service_category.id)
    else
      render :action => 'new'
    end
  end

  def edit
  end

  def edit_options
    @provided_service.build_provided_service_options
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update
    begin
      if @provided_service.update_attributes!(params[:provided_service])
        flash[:notice] = "Successfully updated service."
        if @vendor
          redirect_to fetch_provided_services_service_provider_path(@partner.id, :service_category_id => @partner.service_categories.first.id)
        else
          redirect_to fetch_provided_services_service_provider_path(@service_provider, :service_category_id => @service_category.id)
        end
      else
        redirect_to request.referer
      end
    rescue Exception => e
      flash[:error] = "#{e.message}"
      redirect_to request.referer
    end
  end
  
  def destroy
    if @provided_service.destroy
      flash[:notice] = "Successfully destroyed provided service."
    else
      flash[:error] = "Unable to destroy provided service."
    end
    redirect_to service_provider_provided_services_url(@service_provider)
  end

  def edit_calendar
    @provided_service_option = @provided_service.provided_service_options.find(params[:provided_service_option_id])
    @calendar = @provided_service_option.calendar || @provided_service_option.build_calendar
  end

  def update_calendar
    @provided_service_option = @provided_service.provided_service_options.find(params[:provided_service_option_id])
    @calendar = @provided_service_option.calendar || @provided_service_option.build_calendar
    @calendar.attributes = params[:calendar]
    if @calendar.save
      if @vendor
        redirect_to fetch_provider_service_options_service_provider_path(@partner.id, :service_category_id => @partner.service_categories.first.id)
      else
        redirect_to fetch_provider_service_options_service_provider_path(@service_provider, :service_category_id => @service_category.id)
      end
    else
      render :edit_calendar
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
    @service_product =  @provided_service_option.service_products.new({product_id: params[:service_product].present? && params[:service_product][:product_id].presence || nil})
    if @service_product.save
      flash[:notice] = "Successfully added #{@service_product.try(:product_name)}"
    else
      flash[:error] = "Unable to add #{@service_product.try(:product_name)}"
    end
    redirect_to product_list_service_provider_provided_service_path(@service_provider, @provided_service, :service_category_id => @service_category.id,
                                                                    provided_service_option_id:  @provided_service_option.id)
  end

  def remove_products
    @service_product = @provided_service_option.service_products.find_by_id(params[:service_product_id])
    if @service_product.destroy
      flash[:notice] =  "Successfully removed #{@service_product.try(:product_name)}"
    else
      flash[:error] = "Unable to remove #{@service_product.try(:product_name)}"
    end
    redirect_to product_list_service_provider_provided_service_path(@service_provider, @provided_service, :service_category_id => @service_category.id,
                                                                    provided_service_option_id:  @provided_service_option.id)
  end

  def service_list_for_disable
    @psos = @service_provider.provided_service_options.select{|pso| pso.provided_service_id == params[:id].to_i}
  end

  def disable_service
    @pso = ProvidedServiceOption.find_by_id(params[:pso_id])
    if @pso.update_attributes(is_disabled: true)
      flash[:notice] = "Service disabled Successfully"
    else
      flash[:error]  = "Update failed - Please retry"
    end
    redirect_to service_list_for_disable_service_provider_provided_service_path(id: params[:id] )
  end

  def enable_service
    @pso = ProvidedServiceOption.find_by_id(params[:pso_id])
    if @pso.update_attributes(is_disabled: false)
      flash[:notice] = "Service enabled Successfully"
    else
      flash[:error]  = "Update failed - Please retry"
    end
    redirect_to service_list_for_disable_service_provider_provided_service_path(id: params[:id] )
  end

  private

  def set_second_level_menu_to_services_or_vendor
    @show_second_level_menu = true
    @selected_nav_link = (@vendor == true ? "vendors" : "services")
  end

  def get_service_provider
    @service_provider = current_user.employed_by
  end

  def referer
    request.referer.present? ? request.referer.split('/').last : 'edit'
  end

  def get_service_provider_or_partner
    if params[:service_provider_id] != current_company.id.to_s
      @service_provider = current_company.vendors.find_by_id(params[:service_provider_id])
      if @service_provider.blank?
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(partners_path(:partner => VENDOR))
      else
        @partner = @service_provider
        @vendor = true
      end
    else
      get_service_provider
      @vendor = false
    end
  end

  def get_service_category
    if params[:service_category_id].present?
      service_category = ServiceCategory.find_by_id(params[:service_category_id])
    end
    service_category = ServiceCategory.find_by_name(ServiceCategory::TRANSPORTATION) if service_category.blank?
    @service_category = service_category if @service_provider.subscribed_to_service_category?(service_category)
    if @service_category.blank?
      redirect_to_referer_or_default(service_provider_path(@service_provider))
    end
  end

  def get_provided_service
    @provided_service = @service_provider.provided_services.find_by_id(params[:id])
    if @provided_service.present? && params[:provided_service_option_id].present?
      @provided_service_option = @provided_service.provided_service_options.find_by_id(params[:provided_service_option_id])
    end
  end
end
