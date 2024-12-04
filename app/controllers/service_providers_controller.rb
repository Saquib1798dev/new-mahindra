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

class ServiceProvidersController < DesktopController
  before_action :management_or_manage_permission
  before_action :service_provider_login_required, :except => [:serviced_truck_categories, :serviced_truck_categories_index, :update_serviced_truck_categories, 
                                                              :serviced_states, :update_serviced_states, :fetch_serviced_truck_categories,
                                                              :create_available_serviced_truck_categories, :fetch_provided_services, :create_available_provided_services,
                                                              :fetch_provider_service_options, :update_provider_service_options, :create_provider_service_options,
                                                              :configure_serviced_truck_category, :update_serviced_truck_category]
  before_action :get_service_provider,            :except => [:serviced_truck_categories, :serviced_truck_categories_index, :update_serviced_truck_categories, 
                                                              :serviced_states, :update_serviced_states, :fetch_serviced_truck_categories,
                                                              :create_available_serviced_truck_categories, :fetch_provided_services, :fetch_provider_service_options,
                                                              :create_available_provided_services, :create_provider_service_options, :configure_serviced_truck_category, :update_serviced_truck_category]
  before_action :get_service_provider_or_partner, :only   => [:serviced_truck_categories, :serviced_truck_categories_index, :update_serviced_truck_categories, 
                                                              :serviced_states, :update_serviced_states, :fetch_provider_service_options,
                                                              :fetch_serviced_truck_categories, :create_available_serviced_truck_categories, :fetch_provided_services,
                                                              :create_available_provided_services, :create_provider_service_options, :configure_serviced_truck_category, :update_serviced_truck_category]
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_service_provider # this uses vendor flag

  before_action :get_service_category,            only: [:fetch_provided_services, :create_available_provided_services, :fetch_provider_service_options,
                                                         :update_provider_service_options, :create_provider_service_options] # This is for provided services

  def show
    @corporate_office = @service_provider.primary_facility
    # initialize_map([@corporate_office], 7, focus=true)
    @audits = @service_provider.audits.descending.limit(5)
  end

  def edit
    @corporate_office = @service_provider.primary_facility
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update
    if @service_provider.update_attributes(params[:service_provider])
      flash[:notice] = "Successfully updated information."
      redirect_to @service_provider
    else
      @corporate_office = @service_provider.primary_facility
      render :action => 'edit'
    end
  end

  def serviced_states
    @serviced_states = @service_provider.build_serviced_states
  end

  def update_serviced_states
    if @service_provider.update_attributes(params[:service_provider])
      flash[:notice] = "Successfully updated information."
      redirect_to_self_or_partner
    else
      flash[:error]  = "Error in updating information."
      render :action => 'serviced_states'
    end
  end
  
  def serviced_truck_categories
    @service_provider.build_serviced_truck_categories
    @truck_categories = TruckCategory.order("name ASC").all # This is sort of hack, think of something more clever.
  end

  def fetch_provider_service_options
    @provided_services = @service_provider.provided_services_for(@service_category)
  end

  def create_provider_service_options
    begin
      if @service_provider.update_attributes!(params[:service_provider])
        flash[:notice] = "Successfully created service options."
        redirect_to request.referer
      else
        render :action => 'fetch_provider_service_options'
      end
    rescue Exception => e
      flash[:error] = "#{e.message}"
      redirect_to request.referer
    end
  end

  def update_provider_service_options
    provided_services = params['service_provider']['provided_services_attributes']
    begin
      provided_services.each do |k,v|
        v['provided_service_options_attributes'].each do |key,va|
          @pso = ProvidedServiceOption.find_by_id(va['id'])
          @pso.update_attributes!(va) if @pso.present?
        end
      end
      flash[:notice] = "Successfully updated service options."
      redirect_to request.referer
    rescue Exception => e
      flash[:error] = "#{e.message}"
      redirect_to request.referer
    end
  end

  def fetch_provided_services
    if @vendor
      @service_provider.build_available_vendor_provided_services(current_company.id)
    else
      @service_provider.build_available_provided_services
    end
  end

  def create_available_provided_services
    begin
      params['service_provider']['provided_services_attributes'].each do |k, v|
        if v['should_be_saved_in_db'] == "true"
          @provided_service = @service_provider.provided_services.new(v)
          pso = @provided_service.provided_service_options.build(:service_option_id => @provided_service.try(:service).try(:default_service_option).try(:id))
          if current_company.id != @provided_service.service_provider_id
            if current_company.is_a?(Shipper)
              pso.custom_name = current_company.subscribed_service_options.detect{|ps| ps.service_option_id == @provided_service.service.default_service_option.try(:id)}.try(:custom_name)
            else
              pso.custom_name = current_company.provided_service_options.detect{|ps| ps.service_option_id == @provided_service.service.default_service_option.try(:id)}.try(:custom_name)
            end
          end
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

  def fetch_serviced_truck_categories
    if @vendor
      @service_provider.build_vendor_serviced_truck_categories(current_company.id)
    else
      @service_provider.build_serviced_truck_categories
    end
  end

  def create_available_serviced_truck_categories
    if params[:unsubscribe] == 'true'
          used_truck_categories_count = @service_provider.customer_contracts.joins(:rating_rules).where("rating_rules.serviced_truck_category_id = ?", params[:category_id].to_i).exists?
          truck_category_to_unsubscribe = @service_provider.serviced_truck_categories.select { |s| s.id == params[:category_id].to_i}.last unless used_truck_categories_count 
        if !used_truck_categories_count && truck_category_to_unsubscribe.present?  && truck_category_to_unsubscribe.destroy
          flash[:notice] = "Successfully updated information."
          redirect_to request.referer
        else
          flash[:error]  = "Unabled to update, Truck category is in use."
          redirect_to request.referer
        end
    elsif @service_provider.update_attributes(params[:service_provider])
      flash[:notice] = "Successfully updated information."
      redirect_to request.referer
    else
      flash[:error]  = "Error in updating information."
      render :action => 'serviced_truck_categories'
    end
  end

  def configure_serviced_truck_category
    @subscribed_truck_category = @service_provider.serviced_truck_categories.find_by_id(params[:category_id].to_i)
    render_facebox_block
  end

  def update_serviced_truck_category
    @subscribed_truck_category = @service_provider.serviced_truck_categories.find_by_id(params[:category_id].to_i)
    begin
      @subscribed_truck_category.update_attributes!(params[:serviced_truck_category])
      @subscribed_truck_category.create_product_tag_relationships(current_company, params[:product_tags])
      @subscribed_truck_category.create_facility_tag_relationships(current_company, params[:facility_tags])
      flash[:notice] = "Successfully updated information."
      redirect_to request.referer
    rescue Exception => e
      flash[:error]  = "#{e.message}"
      redirect_to configure_serviced_truck_category_service_provider_path
    end
  end


  def update_serviced_truck_categories
    if @service_provider.update_attributes(params[:service_provider])
      flash[:notice] = "Successfully updated information."
      redirect_to serviced_truck_categories_service_provider_path(current_user.employed_by.id, :service_category_id => current_company.service_categories.first.id)
    else
      flash[:error]  = "Error in updating information."
      render :action => 'serviced_truck_categories'
    end
  end

  def serviced_truck_categories_index
    @serviced_truck_categories = @service_provider.serviced_truck_categories
  end

  def update_service_provider
    if @service_provider.update_attributes(params[:service_provider])
      flash[:notice] = "Successfully updated."
      render json: { success: "Successfully updated" }.as_json
    else
      flash[:error] = @service_provider.errors.first.try(:last) || "Unable to update."
      render json: { error: "Unable to updated" }.as_json
    end
  end
  
  private

  def set_second_level_menu_to_service_provider
    @show_second_level_menu = true
    action = params[:action]
    if action == "serviced_states"
      @selected_nav_link = @vendor == true ? "vendors" : "states"
    elsif action == "serviced_truck_categories_index" || action == "serviced_truck_categories"
      @selected_nav_link = @vendor == true ? "vendors" : "services"
    else
      @selected_nav_link = "service_provider"
    end
  end

  def get_service_provider
    @service_provider = current_user.employed_by
  end

  def get_service_provider_or_partner
    if params[:id] != current_company.id.to_s
      @service_provider = current_company.vendors.find_by_id(params[:id])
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

  def redirect_to_self_or_partner
    redirect_to (@vendor == true ? partner_path(@service_provider, :partner => VENDOR) : 
                service_provider_path(@service_provider))
  end

  #service category for provided services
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

end
