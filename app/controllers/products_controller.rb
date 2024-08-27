# == Schema Information
#
# Table name: products
#
#  id                     :integer          not null, primary key
#  shipper_id             :integer
#  name                   :string(255)
#  uom                    :string(255)
#  length                 :string(255)
#  width                  :string(255)
#  height                 :string(255)
#  unit_type              :string(255)
#  unit_weight            :decimal(12, 3)
#  unit_weight_measure    :string(10)
#  notes                  :text
#  product_category_id    :integer
#  description            :string(255)
#  display_name           :string(510)
#  active                 :boolean          default(TRUE), not null
#  allowable_excursion_id :integer
#  storage_category_id    :integer
#  fifo_period            :string(64)
#  master_pack_quantity   :integer
#
# Indexes
#
#  index_products_on_shipper_id           (shipper_id)
#  index_products_on_shipper_id_and_name  (shipper_id,name) UNIQUE
#

class ProductsController < DesktopController
  before_filter :management_or_manage_permission
# Not reqquired as we are checking management permission
#  before_filter :only => [:new, :create] {|c| c.authorize_filter(:create_product_item) }
#  before_filter :only => [:index, :edit, :update, :deactivate, :show] {|c| c.authorize_filter(:manage_products) }
  before_filter :get_shipper_or_partner
  before_filter :set_second_level_menu_to_products_or_customers

  def index
    if params[:search]
      @products = @company.products.search(params[:search]).order(:name).paginate :page => params[:page], :per_page => 30
    else
      @products = @company.products.order(:name).paginate :page => params[:page], :per_page => 30
    end
  end
  
  def new
    @product = @company.products.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    @product = @company.products.new(params[:product])
    if @product.save
      flash[:notice] = "Successfully created product category."
      redirect_to shipper_product_path(@company, @product)
    else
      render :action => 'new'
    end
  end
  
  def edit
    @product = @company.products.find(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def update
    @product = @company.products.find(params[:id])
    if @product.update_attributes(params[:product])
      flash[:notice] = "Successfully updated product."
      redirect_to shipper_product_path(@company, @product)
    else
      render :action => 'edit'
    end
  end
  
  def deactivate
    @product = @company.products.find(params[:id])
    if @product.deactivate!
      flash[:notice] = "Successfully deactivated product."
    else
      flash[:error] = @product.errors.full_messages.join("<br/>")
    end
    redirect_to shipper_products_path(@company)
  end

  def show
    @product = @company.products.find(params[:id])
    @audits  = @product.audits
  end

  private

  def set_second_level_menu_to_products_or_customers
    @show_second_level_menu = true
    @selected_nav_link = (@customer == true ? "customer" : "products")
  end

  def get_shipper
    @company = current_user.employed_by
    if @company.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default('/')
    end
  end

  def get_shipper_or_partner
    @company = current_company.customers.find_by_id(params[:shipper_id]) || current_company
    if @company.present?
      @partner = @company
      @customer = @company.is_a?(Shipper) ? true : false 
    elsif @company.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(partners_path(:partner => CUSTOMER))
    else
      get_shipper
      @customer = false
    end
    @is_primary_customer = current_company.primary_customers.where(id: @company.id).present?
  end
end
