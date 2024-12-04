# == Schema Information
#
# Table name: allowable_excursions
#
#  id              :integer          not null, primary key
#  shipper_id      :integer
#  code            :string(64)
#  description     :string(256)
#  min_temperature :float
#  max_temperature :float
#  creator_id      :integer
#  updater_id      :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#

class AllowableExcursionsController < DesktopController
  before_action :management_login_required
  before_action :set_second_level_menu_to_products_or_customers
  before_action :get_shipper_or_partner

  def index
    @partner = @company
    @allowable_excursions = @company.allowable_excursions
  end

  def new
    @allowable_excursion = @company.allowable_excursions.new
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def create
    @allowable_excursion = @company.allowable_excursions.new(params[:allowable_excursion])
    if @allowable_excursion.save
      flash[:success] = 'Successfully created excursion!'
      redirect_to shipper_allowable_excursions_path
    else
      flash[:error] = 'Failed to create excursion!'
      redirect_to shipper_allowable_excursions_path
    end
  end

  def show
    @partner = @company
    @allowable_excursion = AllowableExcursion.find(params[:id].to_i)
  end

  def edit
      @allowable_excursion = AllowableExcursion.find(params[:id].to_i)
      respond_to do |format|
        format.html
        format.js { render_to_facebox }
      end
  end

  def update
    @allowable_excursion = AllowableExcursion.find(params[:id].to_i)
    if @allowable_excursion.update_attributes(params[:allowable_excursion])
      flash[:success] = 'Successfully updated excursion!'
      redirect_to shipper_allowable_excursions_path
    end
  end

  def destroy
    @allowable_excursion = AllowableExcursion.find(params[:id].to_i)
    if @allowable_excursion.destroy
      flash[:success] = 'Successfully deleted excursion!'
      redirect_to shipper_allowable_excursions_path
    end
  end

  def set_second_level_menu_to_products_or_customers
    @show_second_level_menu = true
    @selected_nav_link = (@customer == true ? "customers" : "products")
  end

  def get_shipper_or_partner
    @company = Company.find_by_id(params[:shipper_id].to_i)
    @is_primary_customer = current_company.primary_customers.where(id: @company.try(:id)).present?
  end
end
