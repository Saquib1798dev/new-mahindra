class Shipper < Company
  include AASM
  include ExtendedProperties

  MARKETING_CHANNELS    = ['from_a_friend', 'web_search', 'email', 'brochure']
  FREQUENCY_OF_SHIPPING = ['Just this time', 'Occasionally', 'Every week']

  aasm :column => :state do
    state            :created, :initial => true
    state            ACTIVE_STATE
    state            :suspended
    state            :rejected

    event :approve do
      transitions :from => :created, :to => ACTIVE_STATE,
              :after => :process_all_onhold_quotes
    end
    event :suspend do
      transitions :from => [ACTIVE_STATE, :created], :to => :suspended
    end
    event :activate do
      transitions :from => :suspended, :to => ACTIVE_STATE
    end
    event :decline do
      transitions :from => [:created, ACTIVE_STATE, :suspended], :to => :rejected
    end
  end
  #=============================================#

  has_many :lrs
  has_many :quotes,                     :foreign_key => 'requester_id',   :dependent => :destroy
  has_many :proposal_requests,          :foreign_key => 'requester_id',   :dependent => :destroy
  has_many :message_details,            :as => :messageable

  has_many :subscribed_services, -> {
          includes(service: :service_category)
            .where(service_categories: { category_type: ServiceCategory::TYPE_TRANSPORTATION }).references(service: :service_category)
        }, dependent: :destroy, class_name: 'ProvidedService', foreign_key: 'service_provider_id'

  has_many :all_subscribed_services, :dependent => :destroy, :class_name => 'ProvidedService', :foreign_key =>  'service_provider_id'

  has_many :subscribed_truck_categories, -> { includes(:truck_category) },
         class_name: 'ServicedTruckCategory',
         foreign_key: 'service_provider_id',
         dependent: :destroy

  has_many :subscribed_transportation_services,
         -> {
           joins(service: :service_category)
           .where(service_categories: { category_type: ServiceCategory::TYPE_TRANSPORTATION })
           .includes(service: :service_category).references(service: :service_category)
         },
         class_name: 'ProvidedService',
         foreign_key: 'service_provider_id',
         dependent: :destroy

  has_many :subscribed_supplementary_services,
         -> {
           joins(service: :service_category)
           .where(service_categories: { name: [ServiceCategory::GENERIC_SUPPLEMENTARY, ServiceCategory::TRANS_SUPPLEMENTARY] })
           .includes(service: :service_category).references(service: :service_category)
         },
         class_name: 'ProvidedService',
         foreign_key: 'service_provider_id',
         dependent: :destroy

  has_many :subscribed_service_options,-> { includes(service_option: { service: :service_category }).references(service_option: { service: :service_category }) },
         through: :subscribed_services,
         source: :provided_service_options

  has_many :subscribed_transportation_service_options,
  -> { includes(service_option: { service: :service_category }).references(service_option: { service: :service_category }) },
         through: :subscribed_transportation_services,
         source: :provided_service_options

  has_many :subscribed_supplementary_service_options, -> { includes(service_option: { service: :service_category }).references(service_option: { service: :service_category }) },
         through: :subscribed_supplementary_services,
         source: :provided_service_options

  has_many :allowable_excursions
  extend_properties_with       :shipper_extended_properties, default: { driver_app_label_print_template: "default"}, participants: :participants
  #=============================================#

  attr_accessor          :auto_suggested_company_id, :company_already_exist ,:country_code
  # accepts_nested_attributes_for :subscribed_services

  #validate               :primary_user_should_have_login_on_activate
  validates_inclusion_of :tt_marketing_channel, :in => MARKETING_CHANNELS, :allow_blank => true
  validates_inclusion_of :frequency_of_shipping, :in => FREQUENCY_OF_SHIPPING, :allow_blank => true
  #=============================================#

  def process_all_onhold_quotes
    all_quotes = quotes.where(:status => Quote::PROCESSING)
    all_quotes.each { |q| q.initialize_and_process_quote_responses }
  end

  def find_ship_to_facilities_like(str)
    return [] if str.blank? || str.length < 3
    facilities.where('LOWER(name) LIKE ?', "#{str}%").where(:is_ship_to_address => true)
  end

  def find_ship_from_facilities_like(str)
    return [] if str.blank? || str.length < 3
    facilities.where('LOWER(name) LIKE ?', "#{str}%").where(:is_ship_from_address => true)
  end

  def subscribed_service_option_list
    ids=subscribed_services.map(&:id)
    subscribed_service_option_list = ProvidedServiceOption.where(provided_service_id: ids, is_disabled: false)
    subscribed_service_option_list.map { |s| [s.name, s.id,{"data-is_partial_load" => s.service_option.service.is_partial_load}] }
  end

  def build_available_subscribed_services(category_type = ServiceCategory::TYPE_TRANSPORTATION)
    process_exisiting_subscribed_services
    all_service_ids = Service.services_for_category(category_type).collect { |t| t.id }
    subscribed_service_ids = subscribed_services.collect { |t| t.service.id }

    subscribed_services_to_be_build = all_service_ids - subscribed_service_ids
    all_service_ids.each do |service_id|
      if subscribed_services_to_be_build.include?(service_id)
        self.subscribed_services.build(:service_id => service_id, :should_be_saved_in_db => false)
      end
    end
  end

  def process_exisiting_subscribed_services
    subscribed_services.map {|t| t.should_be_saved_in_db = true }
  end

  def build_available_subscribed_supplementary_services(category_type = ServiceCategory::TYPE_SUPPLEMENTARY)
    process_exisiting_subscribed_supplementary_services
    all_service_ids = Service.services_for_category(category_type).reject{|s| s.service_category&.name == ServiceCategory::VEHICLE_SUPPLEMENTARY}.collect { |t| t.id }
    subscribed_supplementary_service_ids = subscribed_supplementary_services.collect { |t| t.service.id }

    supplementary_services_to_be_subscribed= all_service_ids - subscribed_supplementary_service_ids
    all_service_ids.each do |service_id|
      if supplementary_services_to_be_subscribed.include?(service_id)
        self.subscribed_supplementary_services.build(:service_id => service_id, :should_be_saved_in_db => false)
      end
    end
  end

  def build_available_customer_subscribed_supplementary_services(company_id)
    process_exisiting_subscribed_supplementary_services
    company = Company.find_by_id(company_id)
    if company.is_a?(ServiceProvider)
      company_service_ids = company.provided_supplementary_services.reject{|s| s.service&.service_category&.name == ServiceCategory::VEHICLE_SUPPLEMENTARY}.collect{|t| t.service.id}
    else
      company_service_ids = company.subscribed_supplementary_services.reject{|s| s.service&.service_category&.name == ServiceCategory::VEHICLE_SUPPLEMENTARY}.collect { |t| t.service.id }
    end
    subscribed_supplementary_services = self.subscribed_supplementary_services.select{|p| company_service_ids.include?(p.service_id) }
    customer_subscribed_supplementary_service_ids = subscribed_supplementary_services.collect{|t| t.service_id}
    customer_supplementary_services_to_be_subscribed = company_service_ids - customer_subscribed_supplementary_service_ids
    company_service_ids.each do |service_id|
      if customer_supplementary_services_to_be_subscribed.include?(service_id)
        self.subscribed_supplementary_services.build(:service_id => service_id, :should_be_saved_in_db => false, outsourced: false)
      end
    end
  end

  def process_exisiting_subscribed_supplementary_services
    subscribed_supplementary_services.map {|t| t.should_be_saved_in_db = true }
  end

  def transporter_selection_list(current_transporter = nil)
    transporters = allowed_service_providers.map { |s| [s.name, s.id] }
    current_transporter.present? ? transporters - [[current_transporter.name, current_transporter.id]] :
                                   transporters
  end

  def truck_category_list
    subscribed_truck_categories.map { |s| [s.name, s.truck_category_id] }.unshift(["Select", nil])
  end

  def build_subscribed_truck_categories
    process_exisiting_subscribed_truck_categories

    all_truck_category_ids = TruckCategory.all.collect{|t| t.id}
    existing_truck_category_ids = subscribed_truck_categories.collect { |t| t.truck_category.id }

    truck_categories_to_be_build = all_truck_category_ids - existing_truck_category_ids
    all_truck_category_ids.each do |truck_category_id|
      if truck_categories_to_be_build.include?(truck_category_id)
        self.subscribed_truck_categories.build(:truck_category_id => truck_category_id, :should_be_saved_in_db => false)
      end
    end
    subscribed_truck_categories.sort_by {|sc| [sc.id.blank?.to_s, sc.truck_category_id]}
  end


  def update_subscribed_truck_categories(params)
    truck_categories_params = params["subscribed_truck_categories"]
    to_be_created     = truck_categories_params.select { |k, v| v["id"].blank? && v["should_be_saved_in_db"] == "true" }
    to_be_deleted     = truck_categories_params.select { |k, v| v["id"].present? && v["should_be_saved_in_db"] == "false" }
    flag              = true
    Shipper.transaction do
      to_be_created.each do |key, value|
        flag = self.subscribed_truck_categories.create!(value) && flag
      end
      to_be_deleted.each do |key, value|
        stc = self.subscribed_truck_categories.find_by_id(value['id'].to_i)
        if stc.present?
          flag = stc.destroy && flag
        end
      end
    end
    flag
  end

  def booking_dashboard_quotes(page, _facility_ids=nil)
    _ids = Quote.where(*condition_for_booking_dashboard_quotes(_facility_ids)).select(:id).map(&:id)
    query = Quote.where(id: _ids).order('id DESC').includes(include_for_booking_dashboard_quotes).all
    query.paginate(page: page, per_page: 20)
  end

  def dashboard_quotes(page, _facility_ids=nil)
    _ids = Quote.where(*condition_for_dashboard_quotes(_facility_ids)).order('id DESC').select(:id).map(&:id)
    query = Quote.where(id: _ids).order('id DESC').includes(include_for_dashboard_quotes).all
    query.paginate(page: page, per_page: 20)
  end

  protected

  def process_exisiting_subscribed_truck_categories
    subscribed_truck_categories.map {|t| t.should_be_saved_in_db = true }
  end


  def primary_user_should_have_login_on_activate
    if self.active? && self.primary_user.login.blank?
      errors.add(:base, "Primary user should have login assigned before shipper can be activated")
    end
  end

  def generate_login_for_users
    self.users.each do |user|
      if user.login.blank?
        user.generate_login
        user.save(false) # don't run the validations.
      end
    end
  end

  def condition_for_booking_dashboard_quotes(_facility_ids=nil)
    Array.new.tap do |conditions|
      conditions[0] = "is_booked = ? AND status in (#{Request::DASHBOARD_STATUSES}) AND requestable_id IS NULL"
      conditions << true
      #conditions[0] << " and  ready_for_pickup_at < ?"
      #conditions << 2.months.ago
      add_permissions_for_quotes(conditions, _facility_ids)
    end
  end

  def condition_for_dashboard_quotes(_facility_ids=nil)
    Array.new.tap do |conditions|
      conditions[0] = "is_booked = ? AND status != ? AND requestable_id IS NULL"
      conditions << false << Request::CANCELED
      add_permissions_for_quotes(conditions, _facility_ids)
    end
  end

  def add_permissions_for_quotes(conditions, _facility_ids=nil)
    conditions[0] = " 1 = 1 " if conditions[0].blank?
    conditions[0] << " AND exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = requests.id"
    conditions << Request.to_s
    conditions[0] << " and company_id = ? and permission_bits & ? = ?"
    conditions << self.id << MANAGE << MANAGE
    if _facility_ids.present?
      conditions[0] << " and facility_id in (?)"
      conditions << _facility_ids
    end
    conditions[0] << ")"
  end

  def include_for_booking_dashboard_quotes
    Array.new.tap do |includes|
      includes << :events << :truck_category << :origin_facility << :destination_facility
      includes << {:lrs => :events}
      includes << {:quote_service_provider_responses => [:service_provider, :permissions, {:serving_facility => :primary_user}]}
      includes << :permissions
    end
  end

  def include_for_dashboard_quotes
    Array.new.tap do |includes|
      includes << :events << :truck_category
      includes << :lrs
      includes << {:quote_service_provider_responses => [:service_provider, :permissions]}
      includes << :permissions
    end
  end
end

# == Schema Information
#
# Table name: companies
#
#  id                                    :integer          not null, primary key
#  name                                  :string(255)
#  created_at                            :datetime
#  updated_at                            :datetime
#  creator_id                            :integer
#  updater_id                            :integer
#  type                                  :string(255)
#  tt_marketing_channel                  :string(20)
#  terms_and_conditions                  :boolean
#  state                                 :string(10)       default("created")
#  website                               :string(255)
#  is_booking_agent                      :boolean
#  frequency_of_shipping                 :string(255)
#  show_names                            :boolean          default(FALSE)
#  logo_file_name                        :string(255)
#  logo_content_type                     :string(255)
#  logo_file_size                        :integer
#  logo_updated_at                       :datetime
#  generate_customer_invoices            :boolean
#  generate_self_billing_invoices        :boolean
#  should_auto_book_requests             :boolean
#  cst_number                            :string(25)
#  st_number                             :string(25)
#  generate_documentation_info           :boolean          default(FALSE)
#  is_payment_enabled                    :boolean          default(FALSE)
#  is_mediator                           :boolean          default(FALSE)
#  is_transporter                        :boolean          default(FALSE)
#  is_fleet_owner                        :boolean          default(FALSE)
#  is_broker                             :boolean          default(FALSE)
#  outbound_api_url                      :string(150)
#  email_notification_sender_id          :string(255)
#  theme                                 :string(32)
#  short_code                            :string(25)
#  host_url                              :string(127)
#  sms_sender_id                         :string(6)
#  password_scheme                       :string(24)
#  code                                  :string(64)
#  gps_integration_class                 :string(48)
#  tracking_url_scheme                   :string(255)
#  ready_for_pickup_interval             :integer
#  tracking_integration_class            :string(255)
#  curvature                             :float
#  default_average_kms_per_day           :float
#  validate_vehicle_type                 :boolean          default(FALSE)
#  accepted_term_required                :boolean          default(FALSE)
#  appointment_lead_days                 :integer
#  accounting_category                   :string(255)
#  vertical                              :string(255)
#  analytics_enabled                     :boolean
#  shipment_should_have_customer_rate    :boolean          default(FALSE)
#  shipment_should_have_vendor_rate      :boolean          default(FALSE)
#  shipment_should_have_service_lane     :boolean          default(FALSE)
#  password_expiration_interval          :integer
#  lr_range_inherit_from_company_id      :integer
#  seal_number_not_required              :boolean          default(FALSE)
#  sms_integration_class                 :string(255)
#  eta_based_on                          :string(255)
#  is_generic_customer                   :boolean
#  consignor_address_type                :string(255)
#  consignee_address_type                :string(255)
#  system_generated_code                 :boolean          default(FALSE)
#  compute_google_based_eta              :boolean          default(FALSE)
#  unloading_hours                       :float
#  company_ref1                          :string(255)
#  company_ref2                          :string(255)
#  company_ref3                          :string(255)
#  company_group_id                      :integer
#  customer_book_closure_date            :date
#  payment_terms                         :string(255)
#  eway_bill_process_requirement         :string(255)
#  eway_api_integration_class_name       :string(255)
#  create_trip_always_for_vehicle_indent :boolean          default(FALSE)
#  provision_cycle_period                :string(255)
#  provision_cycle_starting_date         :integer
#  customer_delivery_feedback_required   :boolean          default(FALSE)
#  revenue_provision_required            :boolean          default(FALSE)
#  cost_provision_required               :boolean          default(FALSE)
#  can_request_revise_invoice            :boolean          default(FALSE)
#  auto_recompute_eta                    :boolean          default(FALSE)
#  auto_book_procurement                 :string(255)
#  e_invoice_integration_class           :string(255)
#  time_zone                             :string(255)
#  route_planning_api_integration_class  :string(255)
#  lr_invoice_number_uniqueness_by       :text
#  sso_config_id                         :integer
#  delivery_verification_required        :boolean
#  ptl_tracking_integration_class        :string(255)
#  allow_ewb_ownership_transfer          :boolean
#  use_acft                              :boolean          default(FALSE)
#  gst_pan_number_validation_type        :string(255)      default("none")
#  company_type                          :string(255)
#  default_tds_percentage_id             :integer
#  digital_signature_adapter             :string(255)
#
# Indexes
#
#  index_companies_on_name  (name)
#  index_companies_on_type  (type)
#
