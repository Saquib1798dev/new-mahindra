# == Schema Information
#
# Table name: companies
#
#  id                             :integer          not null, primary key
#  name                           :string(60)
#  created_at                     :datetime
#  updated_at                     :datetime
#  creator_id                     :integer
#  updater_id                     :integer
#  type                           :string(255)
#  tt_marketing_channel           :string(20)
#  terms_and_conditions           :boolean
#  state                          :string(10)       default("created")
#  website                        :string(255)
#  is_booking_agent               :boolean
#  frequency_of_shipping          :string(255)
#  show_names                     :boolean          default(FALSE)
#  logo_file_name                 :string(255)
#  logo_content_type              :string(255)
#  logo_file_size                 :integer
#  logo_updated_at                :datetime
#  generate_customer_invoices     :boolean
#  generate_self_billing_invoices :boolean
#  should_auto_book_requests      :boolean
#  cst_number                     :string(25)
#  st_number                      :string(25)
#  generate_documentation_info    :boolean          default(FALSE)
#  is_payment_enabled             :boolean          default(FALSE)
#  is_mediator                    :boolean          default(FALSE)
#  is_transporter                 :boolean          default(FALSE)
#  is_fleet_owner                 :boolean          default(FALSE)
#  is_broker                      :boolean          default(FALSE)
#  outbound_api_url               :string(150)
#  email_notification_sender_id   :string(255)
#  theme                          :string(32)
#  short_code                     :string(25)
#  host_url                       :string(127)
#  sms_sender_id                  :string(6)
#  password_scheme                :string(24)
#  code                           :string(64)
#  gps_integration_class          :string(48)
#  tracking_url_scheme            :string(255)
#  ready_for_pickup_interval      :integer
#  tracking_integration_class     :string(255)
#  curvature                      :float
#  default_average_kms_per_day    :float
#  validate_vehicle_type          :boolean          default(FALSE)
#  accepted_term_required         :boolean          default(FALSE)
#  appointment_lead_days          :integer
#  accounting_category            :string(255)
#
# Indexes
#
#  index_companies_on_name  (name)
#  index_companies_on_type  (type)
#

class ShippersController < DesktopController
  before_filter :management_login_required
  before_filter :get_shipper_or_partner
  before_filter :get_shipper
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu
  before_filter :get_service_category, only: [:fetch_shipper_services, :create_available_shipper_services,
                :fetch_shipper_service_options,:create_shipper_service_options, :update_shipper_service_options]


  def show
    @corporate_office = @shipper.primary_facility
    # initialize_map([@corporate_office], 7, focus=true)
  end

  def edit
    @corporate_office = @shipper.primary_facility
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update
    if @shipper.update_attributes(params[:shipper])
      flash[:notice] = "Successfully updated information."
      redirect_to @shipper
    else
      @corporate_office = @shipper.primary_facility
      render :action => 'edit'
    end
  end

  def service_provider_list
    if @shipper.vendors.present?
      @service_providers = @shipper.vendors.order('created_at DESC').paginate :page => params[:page]
      @shipper_network = true
    else
      @service_providers = ServiceProvider.all_active.order('created_at DESC').paginate :page => params[:page]
    end
  end

  def fetch_shipper_services
    @subscribed_services = @shipper.build_available_subscribed_services
  end

  def create_available_shipper_services
    begin
      params['shipper']['subscribed_services_attributes'].each do |k, v|
        if v['should_be_saved_in_db'] == "true"
          @provided_service = @shipper.subscribed_services.new(v)
          pso = @provided_service.provided_service_options.build(:service_option_id => @provided_service.try(:service).try(:default_service_option).try(:id))
          @provided_service.save!
        end
      end
      flash[:notice] = "Successfully created service."
      redirect_to request.referer
    rescue Exception => e
      flash[:error] = "#{e.message}"
      redirect_to request.referer
    end
  end

  def fetch_shipper_truck_categories
    @truck_categories = @shipper.build_subscribed_truck_categories
  end

  def create_available_shipper_truck_categories
    if @shipper.update_subscribed_truck_categories(params[:shipper])
      flash[:notice] = "Successfully created truck categories."
      redirect_to request.referer
    else
      flash[:error]  = "Error in updating information."
      render :action => 'subscribed_truck_categories'
    end
  end

  def fetch_shipper_service_options
    @provided_services = @shipper.subscribed_services_for(@service_category)
  end

  def create_shipper_service_options
    begin
      params['shipper']['subscribed_services_attributes'].each do |k, v|
        @provided_service = @shipper.subscribed_services.find_by_id(v['id'])
        @provided_service.update_attributes!(v)
      end
      flash[:notice] = "Successfully created service options."
      redirect_to request.referer
    rescue Exception => e
      flash[:error] = "#{e.message}"
      redirect_to request.referer
    end
  end

  def update_shipper_service_options
    begin
      params['shipper']['subscribed_services_attributes'].each do |k, v|
        @provided_service = @shipper.subscribed_services.find_by_id(v['id'])
        @provided_service.update_attributes!(v)
      end
      flash[:notice] = "Successfully updated service options."
      redirect_to request.referer
    rescue Exception => e
      flash[:error] = "#{e.message}"
      redirect_to request.referer
    end
  end

  def subscribed_truck_categories
   @selected_nav_link = "services"
   @truck_categories = @shipper.build_subscribed_truck_categories
  end
  
  def update_subscribed_truck_categories
    if @shipper.update_subscribed_truck_categories(params[:shipper])
      flash[:notice] = "Successfully updated information."
      redirect_to subscribed_truck_categories_shipper_path(@shipper)
    else
      flash[:error]  = "Error in updating information."
      render :action => 'subscribed_truck_categories'
    end
  end

  def update_shipper
    if @shipper.update_attributes(params[:shipper])
      flash[:notice] = "Successfully updated."
      render json: { success: "Successfully updated" }.as_json
    else
      flash[:error] = @shipper.errors.first.try(:last) || "Unable to update."
      render json: { error: "Unable to updated" }.as_json
    end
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
    if @shipper.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default('/')
    end
  end

  def get_shipper_or_partner
    @shipper = current_company.customers.find_by_id(params[:id])
    if @shipper.present?
      @partner = @shipper
      @customer = true
    elsif @shipper.blank? && params[:id] != current_company.id.to_s
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(partners_path(:partner => CUSTOMER))
    else
      get_shipper
      @customer = false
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
