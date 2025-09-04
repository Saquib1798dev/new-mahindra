load 'lib/password/simple_password_validator.rb'
require 'memoist'
class Company < ActiveRecord::Base
  # extend ActiveSupport::Memoizable
  include WithScopeConcern
  extend Memoist
  include TranstechHelper
  include CommonTaskEventCreation
  include Notifiable
  include TagConcern
  include AdditionalRefConcern
  include ExtendedProperties
  include Xmlable
  # stampable
  audited except: [:updater_id], allow_mass_assignment: true
  configure_tag manage_privileges: :manage_company_tags

  IMAGE_CONTENT_TYPES = ["image/jpeg", "image/pjpeg", "image/png", "image/x-png", "image/gif"]
  ACTIVE_STATE        = :active
  CREATED_STATE       = :created
  ETA_BASED_ON        = ['Ready For Pickup Date', 'Actual Pickup Date', 'Dispatch Date']
  CONSUMER_ADDRESS_TYPE       = ['C', 'F']
  PROVISION_CYCLE_PERIOD_NEVER    = 'never'
  PROVISION_CYCLE_PERIOD_MONTHLY  = 'monthly'
  PROVISION_CYCLE_PERIODS = [PROVISION_CYCLE_PERIOD_NEVER, PROVISION_CYCLE_PERIOD_MONTHLY]
  AUTO_BOOK_PROCUREMET_REQUIRED     = 'required'
  AUTO_BOOK_PROCUREMET_NOT_REQUIRED = 'not_required'
  AUTO_BOOK_PROCUREMENT_IF_CONTRACT = 'if_rate_contract_configured'
  GST_PAN_NUMBER_VALIDATION_TYPE_NONE = 'none'
  GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY = 'company'
  GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY_GROUP = 'company_group'

  #=============================================#

  has_many          :facilities, :dependent => :destroy do
    def primary
      where(:is_primary => true).first
    end

    def branches
      where('is_address_book = ? OR is_address_book IS ?', false, nil).where(:is_booking_address => false)
    end

    def addresses
      where(:is_address_book => true)
    end

    def ship_to_branches
      where(:is_ship_to_address => true)
    end

    def ship_from_branches
      where(:is_ship_from_address => true)
    end
  end

  has_many          :event_notification_subscriptions
  has_many          :appointment_slots,                :dependent => :destroy
  has_many          :reprocessable_api_requests,      :dependent => :destroy
  has_many          :subscribed_company_privileges,   :dependent => :destroy
  has_many          :custom_privileges,               :dependent => :destroy
  has_many          :subscribed_service_categories,   :dependent => :destroy
  has_many          :calendars,                       :dependent => :destroy
  has_many          :users_through_facility,          :through => :facilities,                :source => :owned_users
  has_many          :users,                           :dependent => :destroy
  has_many          :customer_relationships,          :class_name => 'CompanyRelationship',   :foreign_key => 'vendor_id',   :dependent => :destroy
  has_many          :customers,                       :through => :customer_relationships,    :source => :customer
  has_many          :primary_customer_relationships, -> { where(is_primary_customer: true) },   class_name: 'CompanyRelationship',  foreign_key: 'vendor_id',   dependent: :destroy
  
  has_many          :secondary_customer_relationships,-> { where(is_primary_customer: false) }, class_name: 'CompanyRelationship',  foreign_key: 'vendor_id',   dependent: :destroy
  has_many          :primary_customers,                through: :primary_customer_relationships,    :source => :customer
  has_many          :secondary_customers,              through: :secondary_customer_relationships,  :source => :customer
  has_many          :secondary_customer_facilities,    through: :secondary_customers,         :source => :facilities
  has_many          :customer_facilities,             :through => :customers,                 :source => :facilities
  has_many          :vendor_relationships,            :class_name => 'CompanyRelationship',   :foreign_key => 'customer_id', :dependent => :destroy do 
    def mediator_relationships
      where(:is_vendor_an_intermediary => true)
    end
  end
  has_many          :import_translation_headers
  has_many          :vendors,                         :through => :vendor_relationships,      :source => :vendor
  has_many          :shipper_vendors, -> { where(type: 'Shipper')}, through: :vendor_relationships, source: :vendor
  has_many          :shipper_vendor_facilities, through: :shipper_vendors, source: :facilities
  has_many          :challans,                        :foreign_key => 'shipper_id',           :class_name => 'Challan' # TODO rename this properly.
  has_many          :service_provider_challans,       :foreign_key => 'service_provider_id',  :class_name => 'Challan' # TODO rename this properly.
  has_many          :vehicle_orders,                  :foreign_key => 'shipper_id',           :class_name => 'VehicleOrder'
  has_many          :service_provider_vehicle_orders, :foreign_key => 'service_provider_id',  :class_name => 'VehicleOrder'

  has_many          :outgoing_lrs,                    :foreign_key => 'shipper_id',           :class_name => 'Lr'
  has_many          :challans_or_outgoing_lrs, -> { where(type: ['Lr', 'Challan', 'VehicleOrder'])}   ,    :foreign_key => 'shipper_id',           :class_name => 'TransportOrder'
  has_many          :products,                        :foreign_key => 'shipper_id',           :dependent   => :destroy
  has_attached_file :logo,                            styles: { :medium => "300x300>", :small => "234x104>", :thumb => "100x100>"}, 
                                                      url: '/system/logos/:id/:style/:filename', 
                                                      override_file_permissions: false
  after_post_process :file_permission_hack
  has_many :attachments, as: :attachable, dependent: :destroy, class_name: '::Attachment'
  has_many          :customer_internal_orders,        :class_name => 'InternalOrder',         :foreign_key => 'vendor_id',   :dependent => :destroy
  has_many          :vendor_contracts,                :class_name => 'Contract',              :foreign_key => 'customer_id', :dependent => :destroy
  has_many          :customer_and_general_contracts,  :class_name => 'Contract',              :foreign_key => 'vendor_id',   :dependent => :destroy do
    def customer_contracts
      # where('customer_id IS NOT ?', nil)
      where('customer_id IS NOT NULL OR original_shipper_group_id IS NOT NULL')
    end

    def customer_contracts_for(customer_id)
      customer_id.present? ? where(:customer_id => customer_id) :
                             customer_contracts
    end

    def general_contracts
      where(:customer_id => nil)
    end
  end

  has_many          :vendor_invoices,                :class_name => 'Invoice',              :foreign_key => 'customer_id',        :dependent => :destroy do 
    def internal
      where("invoices.customer_id = invoices.vendor_id")
    end

    def external
      where("invoices.customer_id != invoices.vendor_id")
    end
  end
  has_many          :customer_invoices,              :class_name => 'Invoice',              :foreign_key => 'vendor_id',          :dependent => :destroy do 
    def internal
      where("invoices.customer_id = invoices.vendor_id")
    end

    def external
      where("invoices.customer_id != invoices.vendor_id")
    end
  end


  has_many          :saved_reports,                  :class_name => 'SavedReport', foreign_key: :creator_company_id
  has_many          :customer_lanes,                 :through => :customer_and_general_contracts
  has_many          :vendor_reconciliations,         :class_name => 'Reconciliation',       :foreign_key => 'customer_id',        :dependent => :destroy
  has_many          :customer_reconciliations,       :class_name => 'Reconciliation',       :foreign_key => 'vendor_id',          :dependent => :destroy
  has_many          :payments,                       :class_name => 'Payment',              :foreign_key => 'payor_id'
  has_many          :receipts,                       :class_name => 'Payment',              :foreign_key => 'payee_id'
  has_many          :created_lanes,                  :class_name => 'Lane',                 :foreign_key => 'creator_company_id', :dependent => :destroy
  has_many          :created_vehicle_availabilities, :class_name => 'VehicleAvailability',  :foreign_key => 'creator_company_id', :dependent => :destroy
  has_many          :vehicle_availabilities,         :class_name => 'VehicleAvailability',  :foreign_key => 'service_provider_id',:dependent => :destroy
  has_many          :subscribed_drivers,             dependent: :destroy
  has_many          :drivers,                        :through => :subscribed_drivers
  has_many          :lr_ranges,  -> { where({:range_type => NumericRange::RANGE_TYPE_LR})},                    :class_name => 'NumericRange', :dependent => :destroy
  has_many          :pickup_request_ranges, -> { where({:range_type => NumericRange::RANGE_TYPE_PICKUP_REQUEST})},         :class_name => 'NumericRange', :dependent => :destroy
  has_many          :manifest_ranges,  -> { where({:range_type => NumericRange::RANGE_TYPE_MANIFEST})},              :class_name => 'NumericRange',  :dependent => :destroy
  has_many          :custom_ranges,    -> { where({:range_type => NumericRange::RANGE_TYPE_CUSTOM})},              :class_name => 'NumericRange', :dependent => :destroy
  has_many          :invoice_reference_ranges, -> { where({:range_type => NumericRange::RANGE_TYPE_INVOICE_REFERENCE})},      :class_name => 'NumericRange', :dependent => :destroy
  has_many          :vendor_invoice_reference_ranges,    -> { where({:range_type => NumericRange::RANGE_TYPE_VENDOR_INVOICE_REFERENCE})},      :class_name => 'NumericRange', :dependent => :destroy
  has_many          :customer_code_ranges,  -> { where({:range_type => NumericRange::RANGE_TYPE_CUSTOMER_CODE})},         :class_name => 'NumericRange', :dependent => :destroy 
  has_many          :vendor_code_ranges,    -> { where({:range_type => NumericRange::RANGE_TYPE_VENDOR_CODE})},       :class_name => 'NumericRange', :dependent => :destroy  
  has_many          :customer_note_ranges,   -> { where({:range_type => NumericRange::RANGE_TYPE_CUSTOMER_NOTE})},     :class_name => 'NumericRange', :dependent => :destroy 
  has_many          :vendor_note_ranges,   -> { where({:range_type => NumericRange::RANGE_TYPE_VENDOR_NOTE})},     :class_name => 'NumericRange', :dependent => :destroy 
  has_many          :privilege_groups,               :dependent => :destroy
  has_many          :custom_templates,               :dependent => :destroy
  has_one           :company_analytics_config,       :dependent => :destroy
  belongs_to        :company_association
  belongs_to        :lr_range_inherit_from_company,  :class_name => 'Company'
  # belongs_to        :company_group
  has_many :company_group_companies
  has_many :company_groups, :through => :company_group_companies
  belongs_to        :default_tds,  :class_name => 'CategoryCode', foreign_key: :default_tds_percentage_id
  has_many          :invoice_minimum_charges,        :dependent => :destroy,  :foreign_key => 'vendor_id' do
    def for_customer(customer_id)
      where(:customer_id => customer_id)
    end
    def for_facility(facility_id)
      where(:vendor_facility_id => facility_id)
    end
    def for_customer_and_facility(customer_id, facility_id)
      where(:customer_id => customer_id, :vendor_facility_id => facility_id)
    end
  end

  has_many  :gps_devices,           foreign_key: :service_provider_id, dependent: :destroy
  has_many  :allowable_excursions,  foreign_key: :shipper_id, dependent: :destroy
  has_many  :subscribed_vehicles, dependent: :destroy
  has_many  :managed_vehicles, foreign_key: :managed_by_company_id, class_name: 'Vehicle'
  has_many  :owned_vehicles, foreign_key: :owned_by_company_id, class_name: 'Vehicle'
  has_many  :holds, as: :entityable, dependent: :destroy  
  has_many  :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy
  has_many  :events, :as => :eventable,  :dependent => :destroy
  has_many  :task_types, class_name: "Ct::TaskType"
  has_many  :default_holds, dependent: :destroy
  has_many  :regions
  has_many  :category_codes
  has_many  :fuel_locations,  :dependent => :destroy
  has_many  :payment_accounts,                    :as => :payment_account_entity,  :dependent => :destroy
  has_many  :ledgers,                             :as => :ledgerable,  :dependent => :destroy
  has_many  :pods,                                :foreign_key => 'customer_id', class_name: "Pod"
  #has_many  :async_requests,      :dependent => :destroy
  has_many  :managed_additional_ref_configs, class_name: "AdditionalRefConfig", foreign_key: :shipx_customer_id, dependent: :destroy
  has_many  :seal_ranges,     -> { where({:range_type => NumericRange::RANGE_TYPE_SEAL})},              class_name: "NumericRange",  :dependent => :destroy
  has_many  :provision_periods,   :dependent => :destroy
  has_many  :active_provision_periods,  -> { where(status: ProvisionPeriod::CREATED, active: true )}, class_name: 'ProvisionPeriod'
  has_many  :closed_provision_periods, -> { where(status: ProvisionPeriod::CLOSED, active: false)}, class_name: 'ProvisionPeriod'
  has_many  :reusable_packages_as_shipper, -> { where(company_role: ReusablePackage::COMPANY_ROLE_SHIPPER)}, class_name: 'ReusablePackage'
  has_many  :reusable_packages_as_service_provider,  -> { where(company_role: ReusablePackage::COMPANY_ROLE_SERVICE_PROVIDER)}, class_name: 'ReusablePackage'
  has_many  :activity_slas
  # has_many  :owned_tags, order: :tag, foreign_key: 'shipx_customer_id', class_name: 'Tag', dependent: :destroy
  has_many  :hub_company_relationships,            :class_name => 'HubCompanyRelationship',   :foreign_key => 'vendor_id', :dependent => :destroy
  has_many  :hub_companies,                        :through => :hub_company_relationships,    :source => :hub_company
  #this is the new syntax older was giving no method error
  has_many :owned_tags, -> { order(:tag) }, foreign_key: 'shipx_customer_id', class_name: 'Tag', dependent: :destroy
  #older code
  #has_many :owned_tags, -> { ordered }, foreign_key: 'shipx_customer_id', class_name: 'Tag', dependent: :destroy
  has_one     :parent_company_relationships, class_name:'HubCompanyRelationship', foreign_key: 'hub_company_id'
  has_one     :master_company ,            :through => :parent_company_relationships, :source => :master_company
  has_one     :primary_facility,  -> { where(is_primary: true )},         :class_name => 'Facility'
  has_one     :primary_user,               :through => :primary_facility
  belongs_to  :sso_config
  has_many    :vendor_branch_relationships, :class_name => 'VendorBranchRelationship',   :foreign_key => 'vendor_id', :dependent => :destroy
  has_many    :subscribed_branches,  :through => :vendor_branch_relationships, :source => :subscribed_branch
  has_many    :conditions,  :class_name => 'Condition',  foreign_key: 'shipx_customer_id', :dependent => :destroy
  has_many    :task_rules,  :class_name => 'TaskRule',  foreign_key: 'shipx_customer_id', :dependent => :destroy
  has_many    :managed_extensions, class_name: 'Extension', foreign_key: 'managed_by_company_id', dependent: :destroy
  has_many    :extensions, class_name: 'Extension', dependent: :destroy
  has_many    :payment_tids

  #=============================================#

  accepts_nested_attributes_for :facilities
  accepts_nested_attributes_for :customer_relationships
  accepts_nested_attributes_for :vendor_relationships,
                                :reject_if => proc { |attrs| attrs['is_subscribed'] == 'false' && attrs['id'].blank? }
  accepts_nested_attributes_for :subscribed_company_privileges, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['is_subscribed'] == 'false' && attrs['id'].blank? }
  accepts_nested_attributes_for :subscribed_service_categories, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['is_subscribed'] == 'false' && attrs['id'].blank? }
  accepts_nested_attributes_for :event_notification_subscriptions, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['id'].blank? && ![attrs['by_email'], attrs['by_sms'], attrs['by_shipx_message'], attrs['by_api'], attrs[:by_custom]].map(&:to_s).include?('true') }
  # attr_protected                :logo_file_name, :logo_content_type, :logo_file_size
  attr_accessor                 :is_secondary
  accepts_nested_attributes_for :hub_company_relationships
  #=============================================#

  validates_uniqueness_of           :name,scope: :code, :message => "^Company name is already taken"
  validates_presence_of             :name, :message => "^Company name should be specified"
  validates_numericality_of         :password_expiration_interval, :greater_than => 0, :allow_blank => true
  validates_acceptance_of           :terms_and_conditions, :accept => true, :message => "^Please accept shipX terms and conditions"
  validates_attachment_size         :logo, :less_than => 2.megabytes, :unless => Proc.new { |attrs| attrs.logo.blank? },
                                    :message => "^Logo must be less than 2MB in size."
  validates_attachment_content_type :logo, :content_type => IMAGE_CONTENT_TYPES, :unless => Proc.new { |attrs| attrs.logo.blank? },
                                    :message => "^Invalid image format; only jpeg, png and gif format images allowed."
  validate                          :eta_based_on_validity, if: Proc.new { |c| c.eta_based_on.present? }
  validate                          :validate_consignor_address_type, if: Proc.new { |c| c.consignor_address_type.present? }
  validate                          :validate_consignee_address_type, if: Proc.new { |c| c.consignee_address_type.present? }
  validate                          :validate_code_against_range, :if => Proc.new { |r| !r.is_secondary && r.changed? && r.changes['code'].present? && r.read_attribute(:code).present? }
  validate                          :validate_payment_terms, if: Proc.new { |r| r.changes['payment_terms'].present? && r.payment_terms.present? }
  validate                          :validate_eway_bill_process_requirement, if: Proc.new { |r| r.eway_bill_process_requirement.present? }
  validate                          :validate_time_zone
  validate                          :extended_validation_on_create, on: :create
  validate                          :extended_validation_on_update, on: :update

  
  before_update                     :company_update_event
  before_validation                 :upcase_company_name_and_strip_code
  before_validation                 :generate_and_set_code, :on => :create
  before_validation                 :regenerate_new_code, :if => Proc.new { |x| x.regenerate_code.to_s == "1"}
  after_save                        :update_company_id_in_users
  after_save                        :update_facility_code
  
  before_validation                 :set_payment_terms, if: Proc.new { |r| r.changes['payment_terms'].present? && r.payment_terms.present? }
  before_validation                 :set_lr_invoice_number_uniqueness_by, if: Proc.new {|c| c.changes['lr_invoice_number_uniqueness_by'].present? && c.lr_invoice_number_uniqueness_by.present?}
  validate                          :validate_uniqueness_of_pan
  validate                          :validate_uniqueness_of_gst
  #old code
  after_save                        :initiate_xapian_reindex_for_relationship, :if => Proc.new{ |c| c.changed? }
  #after_commit                        :initiate_xapian_reindex_for_relationship, :if => Proc.new{ |c| c.changed? }
  configure_additional_ref    [:id, :shipx_customer_ids], 'Company', {manage_privileges: :manage_company_additional_ref}
  attr_accessor                     :primary_company_id_for_secondary_customer,:country_code, :parent_company, :regenerate_code
  #=============================================#
  acts_as_xapian :texts =>  [:name, :primary_facility_city, :state, :primary_user_name, :service_category_names, :pan_number, :gst_number],
                 :terms =>  [[:name, "N", "name"], 
                             [:id_to_s, "A", "company"],
                             [:primary_user_name, "U", "user"] ]
  #=============================================
  def self.consumer_company
    @consumer ||= Company.find_by_name(CONSUMER_COMPANY)
  end

  def self.is_consumer?(company_id)
    Company.consumer_company.try(:id) == company_id
  end

  def is_consumer?
    self == Company.consumer_company
  end

  def shipx_customer_id
    shipx_customer&.id
  end

  def shipx_customer_ids
    shipx_customers&.map(&:id)&.uniq&.compact
  end

  def associated_companies
    company_association_id.present? ? Company.where(company_association_id: self.company_association_id).where('id <> ?', self.id) : Company.where("1 =2")
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :company, :company_id => self.id}
    end
  end

  def participants_for_create_update_validations
    Array.new.tap do |array|
      array << {role: :company, company_id: self.shipx_customer&.id || get_current_user&.shipx_customer&.id}
    end
  end

  def company_privilege_symbols
    #this is the new syntax for the below code
    @company_privilege_symbols ||= Rails.cache.fetch("company_privileges/#{self.id}", expires_in: 12.hours) do
  # You can use 'debugger' here to check the data if needed, for debugging
      privilege_records = SubscribedCompanyPrivilege.where(company_id: self.id).includes(:company_privilege)
      privilege_symbols = privilege_records.map { |p| p.company_privilege.name } # Assuming you're accessing 'company_privilege' association's 'name'
      privilege_symbols += ['misc'] # Adding 'misc' to the array
      privilege_symbols += custom_privileges.map { |cp| cp.name }.sort # Adding custom privileges
      privilege_symbols.sort # Sorting everything together
    end
    #privilege_records  = SubscribedCompanyPrivilege.where(:company_id => self.id).includes(:company_privilege)#.references(:company_privilege)
    #privilege_symbols = privilege_records.map   { |p| p.name }.push('misc').sort + custom_privileges.map {|cp| cp.name }.sort
    #syntax rails syntax cache 
    # @company_privilege_symbols ||= Company.cache_fetch(expires_in=12.hours, nil, self ) do
    #    privilege_records  = SubscribedCompanyPrivilege.where(:company_id => self.id).includes(:company_privilege)#.references(:company_privilege)
    #privilege_symbols = privilege_records.map   { |p| p.name }.push('misc').sort + custom_privileges.map {|cp| cp.name }.sort
      #getting all this 
    # end
  end

  def company_privilege_symbols_clear_cache
    Company.cache_delete('company_privilege_symbols', nil, self)
    true #Always returning true in case this is called from any callback
  end

  def has_company_privilege?(privilege_symbol)
    #symbols
    company_privilege_symbols.include?(privilege_symbol.to_s)
  end

  def primary_user_name
    self.primary_user.try(:name)
  end

  def self_or_shipx_customer_sso_config
    sso_config.presence || shipx_customer&.sso_config
  end

  def primary_facility_city
    self.primary_facility.try(:city)
  end

  def has_ftl_service?
    provided_service_options.where(provided_service_id: ftl_provided_services).reject(&:is_disabled?).present?
  end

  # for pagination
  def self.per_page
    5
  end

  def self.transtech
    Transtech.first
  end

  def self.page_title
    'shipX.in' + ': ' + PAGE_TITLE
  end

  def self.fav_icon
    '/shipx_favicon.ico'
  end

  def has_catalog?
    Product.catalog_exists_for?(id)
  end

  # def primary_facility
  #   self.facilities.primary
  # end

  def id_to_s
    id.to_s
  end
  def mediator_relationships
    vendor_relationships.mediator_relationships
  end

  def customer_ids 
    customer_relationships.select(:customer_id).map(&:customer_id)
  end

  def vendor_ids 
    vendor_relationships.select(:vendor_id).map(&:vendor_id)
  end

  def mediator_ids 
    mediator_relationships.select(:vendor_id).map(&:vendor_id)
  end

  def mediators 
    mediator_ids.present? ? self.vendors.select { |v| mediator_ids.include?(v.id) } : [] 
  end

  def is_mediator_for_atleast_one_company? 
    self.customer_relationships.detect { |cr| cr.is_vendor_an_intermediary }.present?  
  end

  def find_company_chain_from(customer) 
    chain_complete = customer.vendor_relationships.empty? || customer.vendor_relationships.detect { |cr| cr.vendor_id ==  self.id }.present? 
    chain_from_customer = [] 
    if (chain_complete) then
      chain_from_customer.push(customer)
    else
      customer.mediators.each do |mediator| 
        chain_from_mediator = find_company_chain_from(mediator)
        if (!chain_from_mediator.empty?) 
          chain_from_customer.push(customer) 
          chain_from_customer.push(*chain_from_mediator) 
          break
        end
      end
    end
    chain_from_customer
  end

  def primary_facility_id
    unless defined? @primary_facility_id then
      @primary_facility_id = primary_facility.try(:id)
    end
    @primary_facility_id
  end

  def primary_facility_id=(id)
    @primary_facility_id = id
    facilities.each do |facility|
      if (facility.is_primary) then
        unless @primary_facility_id == facility.id
          facility.is_primary = false
          facility.save
        end
      else
        if (@primary_facility_id == facility.id)
          facility.is_primary = true
          facility.save
        end
      end
    end
  end

  # def primary_user
  #   self.primary_facility.try(:primary_user)
  # end

  def build_primary_facility
    facility = self.facilities.build
    facility.is_primary = true
    facility
  end

  #Deprecated use build_user instead
  def build_primary_user(facility)
    build_user(facility)
  end

  def build_user(facility) 
    user = facility.users.build
    user
  end

  def branches_and_addresses
    facilities.select { |f| !f.is_booking_address }
  end

  def branches
    facilities.branches
  end

  def addresses
    facilities.addresses
  end

  def ship_to_branches
    facilities.ship_to_branches
  end

  def ship_from_branches
    facilities.ship_from_branches
  end

  def is_ship_from_branch?(facility)
    case facility
    when Facility then ship_from_branches.include?(facility)
    when Fixnum then ship_from_branches.map(&:id).include?(facility)
    else nil
    end
  end

  def is_ship_to_branch?(facility)
    case facility
    when Facility then ship_to_branches.include?(facility)
    when Fixnum then ship_to_branches.map(&:id).include?(facility)
    else nil
    end
  end

  def branches_or_addresses(return_addresses=false)
    return_addresses ? addresses : branches
  end

  def company_update_event
    return unless !id_changed?
    generate_company_event({event_type: Event::UPDATED, description: "#{updated_fields} fields are updated." }) if updated_fields.present? 
    create_event_for_primary_customer_change 
  end 

  def create_event_for_primary_customer_change
    return unless !id_changed?
    vendor_id = get_current_user&.company_id.presence
    return if (vendor_id == self.id)
    company_relationship = CompanyRelationship.where(vendor_id: vendor_id, customer_id: self.id).first if vendor_id.present?
    return unless company_relationship.present?
    is_primary = company_relationship.is_primary_customer
    is_secondary = self.is_secondary
    is_primary_customer_field_changed = (is_primary && is_secondary) || (!is_primary && !is_secondary)
    ct = is_primary ? "secondary customer" : "primary customer"
    generate_company_event({event_type: Event::UPDATED, description: "Marked as #{ct}" }) if is_primary_customer_field_changed
  end

  def create_additional_ref_modified_event!(current_user=nil, notes=nil)
    return nil if notes.blank? || current_user.blank?
    Lr.transaction do
      self.events.create!(:creator_id => current_user.try(:id),
                          :event_type => Event::UPDATED,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("Company", Event::UPDATED).try(:id),
                          :occurred_at => Time.now,
                          :reported_by => current_user.try(:name),
                          :event_location => current_user.try(:facility).try(:full_name),
                          :event_location_facility_id => current_user.try(:facility).try(:id),
                          :description => notes
                          )
    end
  end

  def updated_fields
    fields = []
    filter_fields = ["created_at", "updated_at", "creator_id", "updater_id"]
    fields += changed - filter_fields
    return nil if fields.blank?
    fields = fields.collect(&:capitalize).join(",")
    fields.length > fields[0..225].length ? fields[0..225] << ".." : fields
  end

  def generate_company_event(attrs={})
    self.events.build(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence || "#{self.class.name} - #{self.name} #{Event::CREATED}",
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("Company", attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :reported_by => attrs[:reported_by].presence || nil,
                      :creator_id => self.creator.try(:id),
                      :updater_id => self.creator.try(:id),
                      :occurred_at => attrs[:occurred_at].presence || Time.current).save!
  end

  def event_template_priority_order(company_role_type)
    [self.shipx_customer.id]
  end

  def service_user_facilities(event=nil)
    if self.shipx_customer?
      [[], [], self.primary_facility, [event.try(:event_location_facility_for, [self.id])]]
    else 
      [[], [], self.customers.map(&:primary_facility).compact, [event.try(:event_location_facility_for, customer_ids)]]
    end
  end

  def service_provider_facilities(event=nil)
    if self.shipx_customer?
      [[], [], [self.primary_facility], [event.try(:event_location_facility_for, [self.id])]]
    else  
      [[], [], self.vendors.map(&:primary_facility).compact, [event.try(:event_location_facility_for, vendor_ids)]]
    end
  end

  def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :name, :type, :state, :frequency_of_shipping, :is_transporter, :is_fleet_owner, :website, :cst_number, :st_number,:code ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :name, :type, :state, :frequency_of_shipping, :is_transporter, :is_fleet_owner, :website, :cst_number, :st_number,:code ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def sms_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :name, :type, :state, :frequency_of_shipping, :is_transporter, :is_fleet_owner, :website, :cst_number, :st_number,:code ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def find_products_like(str)
    return [] if str.length < 3
    #self.products.find(:all, :conditions => ["name LIKE ?", "%#{str}%"], :limit => 5)
    Product.find_products_like([self], str)
  end

  def get_consignment_edit_reason_codes
    CategoryCode.where(category: "ConsignmentEditReasonCode", company_id: self.id).map(&:name)
  end

  # Confusing method.. refactor..
  def allowed_service_providers(service_provider_id_short_list = [])
    attached_vendor_ids = vendor_relationships.map(&:vendor_id)

    array_of_ids = [attached_vendor_ids, service_provider_id_short_list].select(&:present?)
    case array_of_ids.length
    when 0 then ServiceProvider.all_active
    when 1 then ServiceProvider.where(state: ACTIVE_STATE, id: array_of_ids.first).all
    when 2 then ServiceProvider.where(state: ACTIVE_STATE, id: array_of_ids.first & array_of_ids.last).all
    end
  end

  def build_document_from_procurement_response(response)
    request = response.request
    requestable = request.requestable
    #consignee_city = request.origin_facility_id == request.destination_facility_id ? 
    consignee_city = requestable.is_a?(Manifest) && requestable.is_delivery_to_customer && !requestable.is_generic_trip? && request.destination_city.blank? ?
                     'MULTIPLE' : request.destination_city
    number_of_stops = requestable.is_a?(Manifest) ? requestable.number_of_stops : nil
    attr_hash =  {:shipper_id => id,
                  :consignor_company_id => request.consignor_company_id,
                  :consignor_company_name => request.consignor_company_name.presence || request.origin_facility.try(:company).try(:name),
                  :consignee_company_id => request.consignee_company_id,
                  :consignee_company_name => request.consignee_company_name.presence || request.destination_facility.try(:company).try(:name),
                  :service_provider_id => response.service_provider_id,
                  :consignor_address_id => request.origin_facility_id,
                  :consignee_address_id => request.destination_facility_id,
                  :consignor_city => request.origin_city,
                  :consignee_city => consignee_city,
                  :weight         => request.weight,
                  :weight_measure => request.weight_measure,
                  :number_of_pieces => requestable.try(:number_of_pieces),
                  :number_of_stops => number_of_stops,
                  :request_id        => request.id,
                  :response_id       => response.id,
                  :is_full_load      => request.is_full_load,
                  :truck_category_id => request.truck_category_id,
                  :serving_facility_at_origin_id => response.serving_facility_id,
                  :serving_facility_at_destination_id => response.delivery_facility_id,
                   # copy response, and request
                   # store number of packages etc..
                   :payment_mode  => request.payment_mode,
                   :distance  => request.distance,
                   :creator_shipper_facility_id =>  request.creator_shipper_facility_id,
                   :all_documents_for_quote_created => request.last_document_for_request?
                  }
    if requestable.is_a?(Lr)
      if requestable.outsourced?
        attr_hash[:volumetric_weight_input] = requestable.read_attribute(:volumetric_weight_input)
        attr_hash[:volumetric_weight_input_measure] = requestable.read_attribute(:volumetric_weight_input_measure)
      else
        attr_hash[:volumetric_weight_input] = requestable.volumetric_weight_input
        attr_hash[:volumetric_weight_input_measure] = requestable.volumetric_weight_input_measure
      end
      attr_hash[:volume] = requestable.volume
      attr_hash[:volume_measure] = requestable.volume_measure
      attr_hash[:weight_updated_manually] = requestable.weight_updated_manually
      attr_hash[:weight_per_cft] = requestable.weight_per_cft
      attr_hash[:is_drop_to_door] = requestable.is_drop_to_door
      attr_hash[:is_pickup_from_door] = requestable.is_pickup_from_door
    end


    attr_hash[:consignor_name]   = request.display_consignor_name
    attr_hash[:consignor_phone]  = request.display_consignor_phone
    attr_hash[:consignor_email]  = request.display_consignor_email

    attr_hash[:consignee_name]   = request.display_consignee_name
    attr_hash[:consignee_phone]  = request.display_consignee_phone
    attr_hash[:consignee_email]  = request.display_consignee_email

    if request.origin_facility_id.present?
      attr_hash[:consignor_address_line1] = request.origin_facility.address_line1
      attr_hash[:consignor_address_line2] = request.origin_facility.address_line2
      attr_hash[:consignor_address_line3] = request.origin_facility.address_line3
      attr_hash[:consignor_city]          = request.origin_facility.city
      attr_hash[:consignor_state]         = request.origin_facility.state
      attr_hash[:consignor_pin]           = request.origin_facility.pin
    elsif request.origin_facility_id.blank? && requestable.respond_to?(:outsourced?) && requestable.outsourced?
      attr_hash[:consignor_address_line1] = requestable.consignor_address_line1
      attr_hash[:consignor_address_line2] = requestable.consignor_address_line2
      attr_hash[:consignor_address_line3] = requestable.consignor_address_line3
      attr_hash[:consignor_city]          = requestable.consignor_city
      attr_hash[:consignor_state]         = requestable.consignor_state
      attr_hash[:consignor_pin]           = requestable.consignor_pin
    else
      attr_hash[:consignor_address_line3] = request.pickup_area
      attr_hash[:consignor_state]         = request.origin_state
      attr_hash[:consignor_pin]           = request.pickup_pincode
    end

      attr_hash[:current_location_facility_id] = requestable.current_location_facility_id if requestable.respond_to?(:outsourced?) && requestable.outsourced? && requestable.current_location_facility_id != requestable.consignor_address_id

    if request.destination_facility_id.present?
      attr_hash[:consignee_address_line1] = request.destination_facility.address_line1
      attr_hash[:consignee_address_line2] = request.destination_facility.address_line2
      attr_hash[:consignee_address_line3] = request.destination_facility.address_line3
      attr_hash[:consignee_city]          = request.destination_facility.city
      attr_hash[:consignee_state]         = request.destination_facility.state
      attr_hash[:consignee_pin]           = request.destination_facility.pin
    elsif request.destination_facility_id.blank? && requestable.respond_to?(:outsourced?) && requestable.outsourced?
      attr_hash[:consignee_address_line1] = requestable.consignee_address_line1
      attr_hash[:consignee_address_line2] = requestable.consignee_address_line2
      attr_hash[:consignee_address_line3] = requestable.consignee_address_line3
      attr_hash[:consignee_city]          = requestable.consignee_city
      attr_hash[:consignee_state]         = requestable.consignee_state
      attr_hash[:consignee_pin]           = requestable.consignee_pin
    else
      attr_hash[:consignee_address_line3] = request.delivery_area
      attr_hash[:consignee_state]         = request.destination_state
      attr_hash[:consignee_pin]           = request.delivery_pincode
    end
    if request.is_full_load
      if response.service_provider.shipx_customer? && !response.service_provider.is_fleet_owner?
        document = self.vehicle_orders.build(attr_hash)
      else
        document = self.challans.build(attr_hash)
      end
      #Indent is spot should not mandate challan/secondary LR is spot
      #if requestable.respond_to?(:booked_response) && requestable.booked_response.try(:contract_id).blank? && requestable.booked_response.try(:total_charge).to_f > 0.0
      #  document.build_or_fetch_transport_order_extension({is_market_vehicle: true})
      #end
    else
      document = self.outgoing_lrs.build(attr_hash)
    end


=begin
    requestable = request.requestable
    if requestable.present? && requestable.is_a?(Lr)
      document.service_id                = request.is_full_load ? Service.ftl_service.try(:id) : Service.partial_load_service.try(:id)
    else
      document.service_id                = request.truck_category_id.present? ? Service.ftl_service.try(:id) : Service.partial_load_service.try(:id)
    end
    if document.service_id.present?
      document.provided_service_option_id = response.service_provider.normal_provided_service_option(document.service).try(:id)
    end
=end
    document.service_id = request.service.id
    #document.provided_service_option_id = response.service_provider.default_provided_service_option_for(request.service, request.service_option)
    document.provided_service_option_id = response.provided_service_option_id
    if document.is_a?(Challan)
      document.fleet_owner          = response.service_provider.try(:name)
      document.fleet_owner_contact  = response.try(:serving_facility).try(:contact_details, '/ ') 
    end
    document
  end

  def update_document_from_procurement_response(response)
    request = response.request
    requestable = request.requestable
    document = requestable&.challan #we need from_challan_id always in trip
    return false unless document.present?
    #consignee_city = request.origin_facility_id == request.destination_facility_id ?
    consignee_city = requestable.is_a?(Manifest) && requestable.is_delivery_to_customer && !requestable.is_generic_trip? && request.destination_city.blank? ?
                     'MULTIPLE' : request.destination_city
    number_of_stops = requestable.is_a?(Manifest) ? requestable.number_of_stops : nil
    attr_hash =  {:shipper_id => id,
                  :consignor_company_id => request.consignor_company_id,
                  :consignor_company_name => request.consignor_company_name.presence || request.origin_facility.try(:company).try(:name),
                  :consignee_company_id => request.consignee_company_id,
                  :consignee_company_name => request.consignee_company_name.presence || request.destination_facility.try(:company).try(:name),
                  :service_provider_id => response.service_provider_id,
                  :consignor_address_id => request.origin_facility_id,
                  :consignee_address_id => request.destination_facility_id,
                  :consignor_city => request.origin_city,
                  :consignee_city => consignee_city,
                  :weight         => request.weight,
                  :weight_measure => request.weight_measure,
                  :number_of_pieces => requestable.try(:number_of_pieces),
                  :number_of_stops => number_of_stops,
                  :request_id        => request.id,
                  :response_id       => response.id,
                  :is_full_load      => request.is_full_load,
                  :truck_category_id => request.truck_category_id,
                  :serving_facility_at_origin_id => response.serving_facility_id,
                  :serving_facility_at_destination_id => response.delivery_facility_id,
                   # copy response, and request
                   # store number of packages etc..
                   :payment_mode  => request.payment_mode,
                   :distance  => request.distance,
                   :creator_shipper_facility_id =>  request.creator_shipper_facility_id,
                   :all_documents_for_quote_created => request.last_document_for_request?
                  }
    if requestable.is_a?(Lr)
      if requestable.outsourced?
        attr_hash[:volumetric_weight_input] = requestable.read_attribute(:volumetric_weight_input)
        attr_hash[:volumetric_weight_input_measure] = requestable.read_attribute(:volumetric_weight_input_measure)
      else
        attr_hash[:volumetric_weight_input] = requestable.volumetric_weight_input
        attr_hash[:volumetric_weight_input_measure] = requestable.volumetric_weight_input_measure
      end
      attr_hash[:volume] = requestable.volume
      attr_hash[:volume_measure] = requestable.volume_measure
      attr_hash[:weight_updated_manually] = requestable.weight_updated_manually
      attr_hash[:weight_per_cft] = requestable.weight_per_cft
      attr_hash[:is_drop_to_door] = requestable.is_drop_to_door
      attr_hash[:is_pickup_from_door] = requestable.is_pickup_from_door
    end


    attr_hash[:consignor_name]   = request.display_consignor_name
    attr_hash[:consignor_phone]  = request.display_consignor_phone
    attr_hash[:consignor_email]  = request.display_consignor_email

    attr_hash[:consignee_name]   = request.display_consignee_name
    attr_hash[:consignee_phone]  = request.display_consignee_phone
    attr_hash[:consignee_email]  = request.display_consignee_email

    if request.origin_facility_id.present?
      attr_hash[:consignor_address_line1] = request.origin_facility.address_line1
      attr_hash[:consignor_address_line2] = request.origin_facility.address_line2
      attr_hash[:consignor_address_line3] = request.origin_facility.address_line3
      attr_hash[:consignor_city]          = request.origin_facility.city
      attr_hash[:consignor_state]         = request.origin_facility.state
      attr_hash[:consignor_pin]           = request.origin_facility.pin
    elsif request.origin_facility_id.blank? && requestable.respond_to?(:outsourced?) && requestable.outsourced?
      attr_hash[:consignor_address_line1] = requestable.consignor_address_line1
      attr_hash[:consignor_address_line2] = requestable.consignor_address_line2
      attr_hash[:consignor_address_line3] = requestable.consignor_address_line3
      attr_hash[:consignor_city]          = requestable.consignor_city
      attr_hash[:consignor_state]         = requestable.consignor_state
      attr_hash[:consignor_pin]           = requestable.consignor_pin
    else
      attr_hash[:consignor_address_line3] = request.pickup_area
      attr_hash[:consignor_state]         = request.origin_state
      attr_hash[:consignor_pin]           = request.pickup_pincode
    end

      attr_hash[:current_location_facility_id] = requestable.current_location_facility_id if requestable.respond_to?(:outsourced?) && requestable.outsourced? && requestable.current_location_facility_id != requestable.consignor_address_id

    if request.destination_facility_id.present?
      attr_hash[:consignee_address_line1] = request.destination_facility.address_line1
      attr_hash[:consignee_address_line2] = request.destination_facility.address_line2
      attr_hash[:consignee_address_line3] = request.destination_facility.address_line3
      attr_hash[:consignee_city]          = request.destination_facility.city
      attr_hash[:consignee_state]         = request.destination_facility.state
      attr_hash[:consignee_pin]           = request.destination_facility.pin
    elsif request.destination_facility_id.blank? && requestable.respond_to?(:outsourced?) && requestable.outsourced?
      attr_hash[:consignee_address_line1] = requestable.consignee_address_line1
      attr_hash[:consignee_address_line2] = requestable.consignee_address_line2
      attr_hash[:consignee_address_line3] = requestable.consignee_address_line3
      attr_hash[:consignee_city]          = requestable.consignee_city
      attr_hash[:consignee_state]         = requestable.consignee_state
      attr_hash[:consignee_pin]           = requestable.consignee_pin
    else
      attr_hash[:consignee_address_line3] = request.delivery_area
      attr_hash[:consignee_state]         = request.destination_state
      attr_hash[:consignee_pin]           = request.delivery_pincode
    end
    if request.is_full_load
      begin
        document.update_attributes!(attr_hash)
      rescue ActiveRecord::RecordInvalid => e
         errors.add(:base, e.message)
      end
    end
    document.service_id = request.service.id
    #document.provided_service_option_id = response.service_provider.default_provided_service_option_for(request.service, request.service_option)
    document.provided_service_option_id = response.provided_service_option_id
    if document.is_a?(Challan)
      document.fleet_owner          = response.service_provider.try(:name)
      document.fleet_owner_contact  = response.try(:serving_facility).try(:contact_details, '/ ')
    end
    document.save! ? document : false
  end

  def self.find_like(str, partner_type=CUSTOMER)
    return [] if str.length < 3
    company_type = case partner_type
                   when CUSTOMER then Shipper.name
                   when HUB_COMPANY then HubCompany.name
                   else ServiceProvider.name
                   end
    #find(:all, :conditions => "name LIKE '#{str}%' AND type = '#{company_type}'", :limit => 10)
    where('name LIKE ?', "#{str}%").where(:type => company_type).limit(10).all
  end

=begin
  # Not needed, name is confusing, consider deleting
  def find_partners_like(str, partner_type=CUSTOMER)
    companies = Company.find_like(str, partner_type)
    if companies.present?
      partners = partner_type == VENDOR ? self.vendors : self.customers
      companies - partners
    else
      []
    end
  end
=end

  def find_all_facilities_like(str)
    return [] if str.blank? || str.size < 3
    selected_companies = Company.where("(companies.id in (select customer_id from company_relationships WHERE vendor_id = ?) OR companies.id in (select vendor_id from company_relationships WHERE customer_id = ?) OR companies.id in(?))", self.id, self.id, [self.id] + (shipx_customer.try(:hub_companies).presence || []).map(&:id))
    selected_companies = selected_companies.where('companies.name like ? OR facilities.code like ? OR facilities.name like ?', "#{str}%", "#{str}%", "#{str}%").eager_load(:facilities)
    selected_facilities = selected_companies.collect { |c| c.facilities }.flatten
  end

  def find_sp_facilities(str, alternate_company_ids=[])
    return [] if str.blank? || str.size < 3
    company_ids = [self.id]
    company_ids += alternate_company_ids if alternate_company_ids.present?
    company_ids += (shipx_customer.try(:hub_companies).presence || []).map(&:id)
    selected_facs = Company.where(:id => company_ids.uniq.compact)
                              .where('companies.name like ? OR facilities.code like ? OR facilities.name like ?', "#{str}%", "#{str}%", "#{str}%")
                              .eager_load(:facilities).collect { |c| c.facilities }.flatten
  end

  def find_sp_facility_id(str, alternate_company_ids=[])
    return nil if str.blank?
    company_ids = [self.id]
    company_ids += alternate_company_ids if alternate_company_ids.present?
    company_ids += shipx_customer.hub_companies.map(&:id)
    selected_facs = Company.where(:id => company_ids.uniq.compact)
                              .where('facilities.name = ? or facilities.code = ?', str, str).eager_load(:facilities).collect { |c| c.facilities }.flatten
    selected_facs.last.try(:id)
  end

  def find_custom_templates(include_self=true, include_primary_customers=false, include_vendors=false, show_expired=false)
    all_ids = []
    all_ids = all_ids + [self.id] if include_self
    all_ids = all_ids + self.primary_customer_ids if include_primary_customers
    all_ids = all_ids + self.vendor_ids if include_vendors
    if show_expired
      all_companies = Company.where(:id => all_ids).eager_load(:custom_templates).where('custom_templates.end_date < ?', Date.current)
    else 
      all_companies = Company.where(:id => all_ids).eager_load(:custom_templates).where('custom_templates.end_date >= ?', Date.current)
    end
    all_templates = all_companies.collect { |c| c.custom_templates  }.flatten    
  end

  def find_primary_customer_facilities_like(str)
    return [] if str.blank? || str.size < 3
    all_ids = primary_customer_ids
    selected_companies = Company.where(:id => all_ids).where('name like ?', "#{str}%").preload(:facilities)
    selected_facilities = selected_companies.collect { |c| c.facilities }.flatten
  end

  def find_customer_facilities(str, include_self=false)
    return [] if str.blank? || str.size < 3
    all_customer_ids = self.customer_ids
    all_customer_ids = all_customer_ids + [self.id] if include_self.present?
    all_customer_ids = all_customer_ids + shippers_extra_customer_ids if self.is_a?(Shipper)
    selected_companies = Company.where(:id => all_customer_ids).where('name like ?', "#{str}%").preload(:facilities)
    selected_facilities = selected_companies.collect { |c| c.facilities }.flatten
  end

  def default_printer_code(printer_code_type)
    @default_printer_code ||= category_codes.where(category: CategoryCode::PRINTER_CODE).select{|c| c.reference_1 == printer_code_type && c.reference_2.blank? }.first&.name
  end

  def is_primary_customer_for_service_provider?(service_provider_id)
    vr = vendor_relationships.where(:vendor_id => service_provider_id).first
    vr.present? && vr.is_primary_customer ? true : false
  end

  #bad place to put in, but need it urgently
  def pretty_print_errors(errors, from_api)
    if errors.present? && from_api
      errors.entries.map { |e| "#{e.first} #{e.last}" }.inspect
    else
      errors.full_messages.join("; ") + ";"
    end
  end



  def add_facility_user_and_relationship(params, related_company, relation_type, from_api=false)
    if related_company.present?
      # it's a hash, so select first element, and then values
      # This statement doesn't work in Ruby 1.8.6
      # facility_attributes = params[:facilities_attributes].first.last
      # user_attributes = facility_attributes.delete(:users_attributes).first.last

      # hack to support api
      if from_api
        facility_attributes = params.to_h.with_indifferent_access
        facility_attributes[:created_through] = THROUGH_API
        # using first in next statement means one can't pass multiple users in facility from API
        user_attributes = facility_attributes[:users_attributes].present? ? facility_attributes.delete(:users_attributes).first : {}
        user_attributes = facility_attributes[:facility_users_attributes] if user_attributes.blank?
        user_attributes = user_attributes&.map { |user| user.values.first["user_attributes"] } if user_attributes.blank?
        user_attributes = {} if user_attributes.blank? # if user tag is also present in the xml
      else
        facility_attributes = params[:facilities_attributes]["0"]
        facility_user_attributes =  facility_attributes.delete(:facility_users_attributes)["0"]
        user_attributes = facility_user_attributes.delete(:user_attributes)
      end
      check_zero_attr = facility_attributes["facility_users_attributes"].any? { |user| user.key?("0") } if facility_attributes["facility_users_attributes"].present?
      facility_attributes.delete("facility_users_attributes")  if check_zero_attr
      user_attributes = user_attributes[0]["0"]["user_attributes"] if check_zero_attr
      facility = Facility.new(facility_attributes) 
      facility.city = City.get_city_by_alias(facility.city,facility.state)
      facility.is_primary = false
      facility.name = "" if facility.name.blank?
      facility.company_id = related_company.id
      user = User.find_by_email(user_attributes[:email]) if user_attributes[:email].present?
      user = related_company.users.find_by_mobile_number(user_attributes[:email]) if user.blank? && user_attributes[:mobile_number].present?
      if user.blank? && !user_attributes.all? { |k, v| v.blank? }
        user_attributes.merge(:company_id => related_company.id)
        user = facility.owned_users.build(user_attributes)
      end
      return_value = []
      begin
       Company.transaction do
          if !facility.save
            return_value = [false, "#{pretty_print_errors(facility.errors, from_api)} Error in creating facility address, please enter mandatory fields", facility, user]
            raise CompanyInvalidException.new
          end
          if user.present?
            if !user.new_record? && user.facility.try(:company_id) != related_company.id
              return_value = [false, "Error: user is already part of a different company", facility, user]
              raise CompanyInvalidException.new
            elsif !user.new_record?
              if !user.update_attributes(user_attributes)
                return_value = [false, "#{pretty_print_errors(user.errors, from_api)} Error in creating user", facility, user]
                raise CompanyInvalidException.new
              end
            else
              if !user.save
                return_value = [false, "#{pretty_print_errors(user.errors, from_api)} Error in creating user", facility, user]
                raise CompanyInvalidException.new
              end
            end
          else
            user = related_company.primary_user
            facility.users << user if user.present?
          end
          if user.blank?
            return_value = [false, "Error in creating user", facility, user]
            raise CompanyInvalidException.new
          end
          if !facility.update_attribute(:primary_user_id, user.id)
            return_value = [false, "#{pretty_print_errors(facility.errors, from_api)} Error in creating facility", facility, user]
            raise CompanyInvalidException.new
          end
          if relation_type == CUSTOMER && self.id != related_company.id
            if !from_api && customer_relationships.find_by_customer_id(related_company.id).blank?
              relationship_attributes = params[:vendor_relationships_attributes].to_a.first&.last
              relationship_attributes[:is_primary_customer] = true if relationship_attributes[:primary_company_id_for_secondary_customer].blank?
              if !self.customer_relationships.create(:vendor_id => self.id, :customer_id => related_company.id,
                                                     :is_primary_customer => relationship_attributes[:is_primary_customer],
                                                     :primary_company_id_for_secondary_customer => relationship_attributes[:primary_company_id_for_secondary_customer])
                return_value = [false, "#{pretty_print_errors(self.errors, from_api)} Error in creating company", facility, user]
                raise CompanyInvalidException.new
              end
            elsif !from_api && params[:vendor_relationships_attributes].present?
              relationship_attributes = params[:vendor_relationships_attributes].to_a.first&.last
              unless (related_company.vendor_relationships.find_by_vendor_id(relationship_attributes[:primary_company_id_for_secondary_customer]).present?)
                if !related_company.vendor_relationships.create(:vendor_id => relationship_attributes[:primary_company_id_for_secondary_customer], :customer_id => related_company.id,
                                                       :is_primary_customer => relationship_attributes[:is_primary_customer])
                return_value = [false, "#{pretty_print_errors(self.errors, from_api)} Error in creating company", facility, user]
                raise CompanyInvalidException.new
                end
              end
            end
          elsif self.id != related_company.id && relation_type != HUB_COMPANY
            if !from_api && vendor_relationships.find_by_vendor_id(related_company.id).blank?
              relationship_attributes = params[:customer_relationships_attributes].to_a.first&.last
              if !self.vendor_relationships.create(:customer_id => self.id, :vendor_id => related_company.id,
                                                   :is_primary_customer => relationship_attributes[:is_primary_customer])
                return_value = [false, "#{pretty_print_errors(self.errors, from_api)} Error in creating company", facility, user]
                raise CompanyInvalidException.new
              end
            end
          elsif self.id != related_company.id && relation_type == HUB_COMPANY
            if !from_api && shipx_customer? && hub_company_relationships.find_by_hub_company_id(related_company.id).blank?
              if !self.hub_company_relationships.create(:vendor_id => self.id, :hub_company_id => related_company.id)
                return_value = [false, "#{pretty_print_errors(self.errors, from_api)} Error in creating company", facility, user]
                raise CompanyInvalidException.new
              end
            end
          end
          return_value = [true, "", facility, user]
        end
      rescue Exception => e
        logger.info "--------------------------"
        logger.info "######## " + e.inspect
        logger.info "######## facility " + facility.inspect if facility.present?
        logger.info "######## user " + user.inspect if user.present?
        logger.info "--------------------------"
        raise CompanyInvalidException.new(return_value[1]) if from_api
      ensure
        return return_value
      end
    end
  end

  def eligible_primary_vendors_for(partner)
    return [[], []] unless partner.present?
    current_vendor_ids = partner.vendor_ids & primary_customer_ids
    if current_vendor_ids.present?
      new_vendor_list = primary_customers.where('customer_id not in (?)', current_vendor_ids).select('companies.id, companies.name').map{|v| [v.name, v.id]}
      current_vendor_list = partner.vendors.where('vendor_id in (?)',  current_vendor_ids).select('companies.id, companies.name').map{|v| [v.name, v.id]}
    else
      new_vendor_list = primary_customers.select('companies.id, companies.name').map{|v| [v.name, v.id]}
      current_vendor_list = []
    end
    return [current_vendor_list + new_vendor_list, current_vendor_ids]
  end

#  def build_vendor_relationships_for(partner)
#    my_primary_customers = primary_customer_ids
#    related_vendor_array = partner.vendors.select { |v| my_primary_customers.include?(v.id) }
#    if partner.vendor_relationships.empty?
#      vendor_relationships_for_partner = my_primary_customers.all.map do |v_id|
#        partner.vendor_relationships.build(:customer_id => partner.id,
#                                           :vendor_id   => v_id,
#                                           :is_subscribed => false)
#      end
#    else
#      all_vendor_ids                   = my_primary_customers
#      related_vendor_ids               = related_vendor_array.map(&:id)
#      remaining_vendor_ids             = all_vendor_ids - related_vendor_ids
#
#      related_vendor_relationships     = partner.vendor_relationships.select { |vr| my_primary_customers.include?(vr.vendor_id) }
#
#      remaining_vendor_relationships   = remaining_vendor_ids.map do |v_id|
#        partner.vendor_relationships.build(:customer_id => partner.id,
#                                           :vendor_id   => v_id,
#                                           :is_subscribed => false)
#      end
#      vendor_relationships_for_partner = related_vendor_relationships + remaining_vendor_relationships
#      vendor_relationships_for_partner.map { |s|  s.is_subscribed = s.new_record? ? false : true; s.is_new_record = !s.is_subscribed; s }
#    end
#  end

  def create_vendor_branch_relationships_for(attrs)
    raise ShipxException.new("Unable to subscribe", self) unless attrs[:facility_id].present?
    self.vendor_branch_relationships.create!(:facility_id => attrs[:facility_id])
  end

  def destroy_vendor_branch_relationships(attrs)
    raise ShipxException.new("Unable to unsubscribe", self) unless attrs[:facility_id].present?
    self.vendor_branch_relationships.where(:facility_id => attrs[:facility_id]).map(&:destroy)
  end

  def create_hub_company_relationships_for(partner)
    raise ShipxException.new("Unable to create company", self) unless self.shipx_customer?
    self.hub_company_relationships.create(:hub_company_id => partner.id, :vendor_id => self.id)
  end

  def create_facility_and_add_customer_to_branch(attrs)
    return false unless attrs["add_customer_to_branch"].present?
    raise ShipxException.new("Unable to find company", self) unless attrs["add_customer_to_branch"]["id"].present?
    raise ShipxException.new("Please provide facility details", self) unless attrs["add_customer_to_branch"]["facilities"].present?
    Company.transaction do
      partner  = customers.where(id: attrs["add_customer_to_branch"]["id"]).last
      raise ShipxException.new("Unable to find customer", self) unless partner.present?
      partner.facilities.each { |f| f.update_attributes!(is_primary: false) }
      facility = partner.facilities.new(attrs["add_customer_to_branch"]["facilities"])
      facility.save!
    end
  end

  def create_primary_vendor_relationships_for(partner, params)
    relationship_params = params.present? ? params[:vendor_relationships_attributes] : []
    company_ids = relationship_params.map(&:to_i)

    current_vendor_ids = partner.vendor_ids & primary_customer_ids

    to_be_deleted_vendor_ids = current_vendor_ids - company_ids
    to_be_created_vendor_ids = company_ids - current_vendor_ids

    flag = true
    begin
      CompanyRelationship.transaction do
        partner.vendor_relationships.where(vendor_id: to_be_deleted_vendor_ids).map(&:destroy)
        to_be_created_vendor_ids.each do |vid|
          partner.vendor_relationships.create!(vendor_id: vid, is_primary_customer:  true)
        end
      end
    rescue => ex
      flag = false
    end
    flag
  end

#  def create_vendor_relationships_for(partner, params)
#    relationship_params = params.present? ? params[:vendor_relationships_attributes] : []
#    vendor_relationships = build_vendor_relationships_for(partner)
#    to_be_created       = vendor_relationships.select{|v| relationship_params.grep(/\d+/, &:to_i).include?(v.vendor_id) &&  v.id.nil? }
#    to_be_deleted       = vendor_relationships.select{|v| !relationship_params.grep(/\d+/, &:to_i).include?(v.vendor_id) && !v.id.nil? }
#    flag              = true
#    CompanyRelationship.transaction do
#      to_be_created.each do |v|
#        flag = partner.vendor_relationships.create(:customer_id => v.customer_id, :vendor_id => v.vendor_id, :is_primary_customer => v.is_primary_customer) && flag
#      end
#      to_be_deleted.each do |v|
#        vr = partner.vendor_relationships.find_by_id(v.id.to_i)
#        if vr.present?
#          flag = vr.destroy && flag
#        end
#      end
#    end
#    flag
#  end

  # TODO I repeat this subscription pattern everywhere, should extract this into a plugin
  def build_subscribed_company_privileges
    if subscribed_company_privileges.empty? # ie, called for the very first time
      CompanyPrivilege.all.map do |c|
        self.subscribed_company_privileges.build(:company_privilege_id => c.id,
                                                 :is_subscribed => false)
      end
    else
      all_company_privilege_ids        = CompanyPrivilege.all.map { |c| c.id }
      subscribed_privilege_ids         = subscribed_company_privileges.map { |s| s.company_privilege_id }
      remaining_privilege_ids          = all_company_privilege_ids - subscribed_privilege_ids

      remaining_privileges             = remaining_privilege_ids.map do |r|
        self.subscribed_company_privileges.build(:company_privilege_id => r,
                                                 :is_subscribed => false)
      end
      subscribed_company_privileges.map { |s| s.is_subscribed = s.new_record? ? false : true; s }.sort_by(&:company_privilege_id)
    end
  end

  def subscribed_privileges
    subscribed_company_privileges.map { |s| s.description }
  end

  def update_privileges(params)
    privileges_params = params[:subscribed_company_privileges_attributes]
    to_be_created     = privileges_params.select { |k, v| v["is_new_record"] == "true" && v["is_subscribed"] == "true" }
    to_be_deleted     = privileges_params.select { |k, v| v["is_new_record"] == "false" && v["is_subscribed"] == "false" }
    flag              = true
    company_privilege_symbols_clear_cache
    Company.transaction do
      to_be_created.each do |key, value|
        flag = self.subscribed_company_privileges.create!(value) && flag if !subscribed_company_privileges.find_by_company_privilege_id(value[:company_privilege_id]).present?
      end
      to_be_deleted.each do |key, value|
        scp = self.subscribed_company_privileges.find_by_id(value['id'].to_i)
        spg = self.privilege_groups.all.collect{|a| a.subscribed_privileges}.flatten.compact.uniq.collect{|sp| sp if sp.privilege_id.to_s == value["company_privilege_id"]}.compact
        if spg.present?
          spg.each{|sp| sp.destroy}
        end
        if scp.present?
          flag = scp.destroy && flag
        end
      end
    end
    flag
  end

  # TODO right now if subscribed_service_categories empty it returns transportation service, strictly for DEMO purposes, instead consider doing a data migration
  def service_categories
    if subscribed_service_categories.empty?
      [ServiceCategory.find_by_name(ServiceCategory::TRANSPORTATION)]
    else
      subscribed_service_categories.map(&:service_category).compact
    end
  end

  def service_category_names
    service_categories.compact.map(&:name).join(" ")
  end

  def subscribed_to_service_category?(service_category)
    service_categories.include?(service_category)
  end

  def provided_services_for(service_category)
    service_category.present? ? provided_services.select { |ps| ps.service.service_category_id == service_category.id } : []
  end

  def subscribed_services_for(service_category)
    service_category.present? ? subscribed_services.select { |ps| ps.service.service_category_id == service_category.id } : []
  end

  def build_subscribed_service_categories
    if subscribed_service_categories.empty? # ie, called for the very first time
      ServiceCategory.all.map do |c|
        self.subscribed_service_categories.build(:service_category_id => c.id,
                                                 :is_subscribed => false)
      end
    else
      all_service_category_ids         = ServiceCategory.all.map { |c| c.id }
      subscribed_category_ids          = subscribed_service_categories.compact.map { |s| s.service_category_id }
      remaining_category_ids           = all_service_category_ids - subscribed_category_ids

      remaining_categories             = remaining_category_ids.map do |r|
        self.subscribed_service_categories.build(:service_category_id => r,
                                                 :is_subscribed => false)
      end
      subscribed_service_categories.map { |s| s.is_subscribed = s.new_record? ? false : true; s }.sort_by(&:service_category_id)
    end
  end

  def subscribed_service_categories_array
    subscribed_service_categories.map { |s| s&.name }.compact
  end

  def update_service_categories(params)
    categories_params = params[:subscribed_service_categories_attributes]
    to_be_created     = categories_params.select { |k, v| v["is_new_record"] == "true" && v["is_subscribed"] == "true" }
    to_be_deleted     = categories_params.select { |k, v| v["is_new_record"] == "false" && v["is_subscribed"] == "false" }
    flag              = true
    Company.transaction do
      to_be_created.each do |key, value|
        flag = self.subscribed_service_categories.create!(value) && flag
      end
      to_be_deleted.each do |key, value|
        scp = self.subscribed_service_categories.find_by_id(value['id'].to_i)
        if scp.present?
          flag = scp.destroy && flag
        end
      end
    end
    flag
  end

  def event_notification_subscriptions_for(role_type, company_role_type)
    return [] if role_type.blank? || company_role_type.blank?
    event_notification_subscriptions.where(:role_type => role_type, :company_role_type => company_role_type).includes(:notification_master_record).sort_by(&:sequence_number)
  end

  def build_notification_subscriptions_for(role_type, company_role_type)
    return if role_type.blank? || company_role_type.blank?
    array_to_return = []
    subscribed_notifications = event_notification_subscriptions_for(role_type, company_role_type)
    if subscribed_notifications.empty?
      array_to_return = NotificationMasterRecord.all_in_sorted_order.map do |nmr|
        self.event_notification_subscriptions.build(:role_type => role_type, :company_role_type => company_role_type,
                                                    :notification_master_record_id => nmr.id,
                                                    :by_email  => false, :by_sms => false, :by_shipx_message => false, :by_api => false, :by_custom => false)
      end
    else
      array_to_return                     = subscribed_notifications
      all_notification_master_ids         = NotificationMasterRecord.all_in_sorted_order.map { |nmr| nmr.id }
      subscribed_notification_master_ids  = subscribed_notifications.map { |s| s.notification_master_record_id }
      remaining_notification_master_ids   = all_notification_master_ids - subscribed_notification_master_ids

      remaining_notification_subscriptions = remaining_notification_master_ids.map do |nmr_id|
        array_to_return << self.event_notification_subscriptions.build(:role_type => role_type, :company_role_type => company_role_type,
                                                                       :notification_master_record_id => nmr_id,
                                                                       :by_email  => false, :by_sms => false, :by_shipx_message => false, :by_api => false, :by_custom => false)
      end
    end
    array_to_return.sort_by(&:name)
  end

  def update_notification_subscriptions(params, role_type, company_role_type)
    return if role_type.blank? || company_role_type.blank?
    if params.present?
      notification_params = params[:event_notification_subscriptions_attributes]
      notification_params = notification_params.reject { |k, v| v["role_type"] != role_type || v["company_role_type"] != company_role_type }

      to_be_created       = notification_params.select do |k, v|
        v["is_new_record"] == "true" && [v["by_email"], v["by_sms"], v["by_shipx_message"], v["by_api"], v["by_custom"]].map(&:to_s).include?('true')
      end

      to_be_updated       = notification_params.select do |k, v|
        v["is_new_record"] == "false" && [v["by_email"], v["by_sms"], v["by_shipx_message"], v["by_api"], v["by_custom"]].map(&:to_s).include?('true')
      end

      to_be_deleted       = notification_params.select do |k, v|
        v["is_new_record"] == "false" && [v["by_email"], v["by_sms"], v["by_shipx_message"], v["by_api"], v["by_custom"]].map(&:to_s).uniq == ['false']
      end

      flag              = true
      Company.transaction do
        to_be_created.each do |key, value|
          flag = self.event_notification_subscriptions.create!(value) && flag
        end
        to_be_updated.each do |key, value|
          ens = self.event_notification_subscriptions.find_by_id(value['id'].to_i)
          if ens.present?
            flag = ens.update_attributes!(value) && flag
          end
        end
        to_be_deleted.each do |key, value|
          ens = self.event_notification_subscriptions.find_by_id(value['id'].to_i)
          if ens.present?
            flag = ens.destroy && flag
          end
        end
      end
      flag
    end
  end

  def fetch_contract_list(contract_type, current_company)
    contracts = contract_type == "VENDOR" ? self.customer_contracts(current_company.id) : 
                                              self.vendor_contracts
    active_contracts = contracts.where('end_date >= ?', Date.today).order('id desc').order('id desc')
    active_contracts = active_contracts.where('vendor_id = ?', current_company&.id).order('id desc') if contract_type == "CUSTOMER"

    active_contracts.map { |gc| ["#{gc.name} - (#{gc.provided_service_option&.name})", gc.id] }.unshift(['Select Contract', ""])
  end

  def customer_contracts(customer_id=nil)
    customer_id.blank? ? customer_and_general_contracts.customer_contracts :
                         customer_and_general_contracts.customer_contracts_for(customer_id)
  end

  def general_contracts
    customer_and_general_contracts.general_contracts
  end

  def contracts
    customer_and_general_contracts
  end

  def active_contracts(contract_type=GENERAL_CONTRACT, page=1)
    query = case contract_type
            when CUSTOMER then customer_and_general_contracts.customer_contracts
            when VENDOR then vendor_contracts
            when MEDIATOR then mediated_contracts
            else customer_and_general_contracts.general_contracts
            end
    query.where('end_date >= ?', Date.today).order('id desc').paginate(page: page, per_page: 20)
  end

  def contracts_by(contract_type=GENERAL_CONTRACT)
    query = case contract_type
            when CUSTOMER then customer_and_general_contracts.customer_contracts
            when VENDOR then vendor_contracts
            when MEDIATOR then mediated_contracts
            else customer_and_general_contracts.general_contracts
            end
    query.includes(:provided_service_option, :internal_order, :customer, :vendor, :holds)
  end

  def mediated_contracts
    # currently mediated contracts only arise from RFP. !!
    mediated_customers = self.customer_relationships.select { |cr|  cr.is_vendor_an_intermediary }
    mediated_customer_ids = mediated_customers.map do |cr| 
      cr.customer_id
    end

    Contract.where(:customer_id => mediated_customer_ids).where("exists (select '1' from entity_permissions
            where permissioned_entity_type = ? and permissioned_entity_id = contracts.id 
            and company_id = ? and (company_role_bits & ?) and (permission_bits & ?) )" , 
            Contract.to_s, self.id, COMPANY_MEDIATOR, READ_WRITE)
  end

  def build_contract(contract_type = GENERAL_CONTRACT, customer_id = nil)
    c = contract_type == VENDOR ? vendor_contracts.build(:customer_id => self.id, :start_date => today, :end_date => today, :is_vendor_contract => true) :
      customer_and_general_contracts.build(:vendor_id => self.id, :customer_id => customer_id, :start_date => today, :end_date => today, :is_customer_contract => true)
    c.defined_by = Contract::DEFINED_BY_TRUCK
    c.is_payment_passing_through = false
    c.is_cost_plus_model = false
    c.cost_plus_percentage = 0
    c
  end

  def today
    Date.current
  end

  def find_contract(contract_id, contract_type = GENERAL_CONTRACT)
    contract = nil
    if (contract_type == MEDIATOR) then 
      contract = mediated_contracts.detect { |c| (c.id == contract_id.to_i) }
    elsif (contract_type == VENDOR) then 
      contract = vendor_contracts.find_by_id(contract_id) 
    else 
      contract = customer_and_general_contracts.find_by_id(contract_id)
    end
    
    return contract
  end

# moved to relationships
#  def primary_customers
#    relationships = customer_relationships.where(:is_primary_customer => true).includes(:customer)
#    relationships.map { |r| r.customer }
#  end

  def primary_customer_ids
    @primary_customer_ids ||= customer_relationships.where(:is_primary_customer => true).select(:customer_id).map(&:customer_id)
  end

  def available_ct_operators
    self.users.ct_operators.select{|ct_o| !Ct::OperatorAssignment.all.map(&:operator_id).include?(ct_o.id)}
  end

# moved to relationships
#  def secondary_customers
#    relationships = customer_relationships.where('is_primary_customer IS ? OR is_primary_customer = ?', nil, false).includes(:customer)
#    relationships.map { |r| r.customer }
#  end

  def shippers_extra_customer_ids
    @extra_customer_ids ||= vendors.where(:type => 'Shipper').select(:vendor_id).map(&:vendor_id)
  end

  def shippers_extra_customers
    @extra_customers ||= vendors.where(:type => 'Shipper').all
  end

  def shippers_companies
    #@shippers_companies ||= customers + shippers_extra_customers
    customers
  end

  def shippers_transporters
    vendors.where(type: 'ServiceProvider')
  end

  def find_shippers_company(c_id)
    (customers.find_by_id(c_id) || vendors.find_by_id_and_type(c_id, 'Shipper')) if c_id.present?
  end

  def find_shippers_transporter(t_id)
    (vendors.find_by_id_and_type(c_id, 'ServiceProvider')) if t_id.present?
  end

  def primary_customer_name_list(hold_check= false)
    return @primary_customer_name_list if @primary_customer_name_list.present?
    query = primary_customers
    query = query.where("not exists  (select '1' from holds where entityable_id = companies.id && entityable_type = 'Company')") if hold_check
    query = query.where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE])
    query = query.select('companies.id, companies.name, companies.code')
    @primary_customer_name_list = query.map { |c| [c.code.present? ? "#{c.name}(#{c.code})" : c.name , c.id] }.sort_by(&:first)
  end

  def secondary_customer_name_list(hold_check= false)
    return @secondary_customer_name_list if @secondary_customer_name_list.present?
    query = secondary_customers
    query = query.where("not exists  (select '1' from holds where entityable_id = companies.id && entityable_type = 'Company')") if hold_check
    query = query.where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE])
    query = query.select('companies.id, companies.name, companies.code')
    @secondary_customer_name_list = query.map { |c| [c.code.present? ? "#{c.name}(#{c.code})" : c.name , c.id]}.sort_by(&:first)
  end

#Unused. Very costly when there are too many secondaries 6/6/2022
  def secondary_facility_name_list(hold_check=false)
    s_facilities = hold_check ? secondary_customer_facilities.includes(:company).where("not exists  (select '1' from holds where entityable_id = companies.id && entityable_type = 'Company')") : secondary_customer_facilities
    @secondary_customer_name_list = s_facilities.includes(:company).where(companies: {state: [Company::CREATED_STATE,Company::ACTIVE_STATE]}).map { |c| [c.code.present? ? "#{c.name}(#{c.code})" : c.name , c.id]}.sort_by(&:first)
  end
#End unused

  def primary_customer_list(include_self=false, include_consumer=false, hold_check=false)
    @primary_customer_list = primary_customer_name_list(hold_check)
    @primary_customer_list.push([Company.consumer_company.name, Company.consumer_company.id]) if include_consumer && Company.consumer_company
    @primary_customer_list.unshift([self.name, self.id]) if include_self
    @primary_customer_list.uniq.unshift(['Select', nil])
  end

  def secondary_customer_list(include_self=false, include_consumer=false, hold_check=false)
    @secondary_customer_list = secondary_customer_name_list(hold_check)
    @secondary_customer_list.push([Company.consumer_company.name, Company.consumer_company.id]) if include_consumer && Company.consumer_company
    @secondary_customer_list.unshift([self.name, self.id]) if include_self
    @secondary_customer_list.uniq.unshift(['Select', nil])
  end

  def shipx_customer_primary_customer_ids
    @shipx_customer_primary_customer_ids ||= primary_customer_ids & ShipxCustomer.pluck(:company_id)
  end

  def shippers_and_shipx_customers_list
    return @shippers_and_shipx_customers_list if @shippers_and_shipx_customers_list.present?
    original_shippers = Company.where(id: shipx_customer_primary_customer_ids).map { |sc| sc.primary_customer_name_list }.flatten(1)
    @shippers_and_shipx_customers_list = (primary_customer_name_list + original_shippers).uniq.sort_by(&:first).unshift(["Select", nil])
  end

  def company_group_and_shipx_customers_company_group_list
    return @company_group_and_shipx_customers_company_group_list if @company_group_and_shipx_customers_company_group_list.present?
    company_groups = CompanyGroup.where(holder_id: [self.id, shipx_customer_primary_customer_ids].flatten, company_type: ["customer", nil, ""]).preload(:holder)
    @company_group_and_shipx_customers_company_group_list = company_groups.compact.uniq.map{ |cg| [cg.compnay_group_fullname_with_company_code , cg.id]}.unshift(['Select', nil])
  end

  def customer_type(second_company_id)
    r = customer_relationships.find_by_customer_id(second_company_id)
    r.is_primary_customer ? PRIMARY : SECONDARY if r.present?
  end

  def primary_customer?(second_company_id)
    customer_type(second_company_id) == PRIMARY
  end

  def vendor?(second_company_id)
    r = vendor_relationships.find_by_vendor_id(second_company_id)
    r.present? ? true : false
  end

  def customer?(second_company_id)
    r = customer_relationships.find_by_customer_id(second_company_id)
    r.present? ? true : false
  end

  def shipx_customer_company_relation(second_company)
    if second_company&.shipx_customer?
      "shipx_customer"
    elsif shipx_customer&.vendor?(second_company)
      "vendor"
    elsif shipx_customer&.primary_customer?(second_company)
      "primary_customer"
    else
      "secondary_customer"
    end
  end

  def relationship_company?(second_company_id)
    customer?(second_company_id) || vendor?(second_company_id)
  end

  def find_customers_like(str, division="Primary")
    return [] if str.length < 3
    #str = CGI::escape(str)
    #division == "Primary" ? primary_customer_name_list.select { |c| c.first.match(/^#{str}/i) } : secondary_customer_name_list.select { |c| c.first.match(/#{str}/i) }
    customers = division == "Primary" ? primary_customers : secondary_customers
    customers.where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE]).where('name like ? OR code like ?', "#{str}%","#{str}%").all
  end

  def find_secondary_facility_like(str)
    return [] if str.length < 3
    query = secondary_customer_facilities.
      where(companies: {state: [Company::CREATED_STATE,Company::ACTIVE_STATE]}).
      order('facilities.name, facilities.code').
      eager_load(:company)
    fl = query.where('facilities.code = ? or facilities.name = ?', str, str).all
    fl += query.where('facilities.code like ? or facilities.name like ?', "#{str}%", "#{str}%").limit(150).all
    fl.uniq.map { |f| [f.facility_name_and_code, f.id] }
  end

  def find_vendors_like(str)
    return [] if str.length < 3
    #str = CGI::escape(str)
    vendors.where('name like ? OR code like ?', "#{str}%","#{str}%").all
  end

  def customer_contract_list_for(str)
    return [] if str.length < 3
    primary_customers_ids  =  primary_customers.where('name like ? OR code like ?' , "#{str}%", "#{str}%").where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE]).map(&:id)
    _contracts             =  contracts.where(customer_id: primary_customers_ids).where(defined_by: ["consignment","truck", "supplementary_service"]).where('suspended_at is null or suspended_at >= ?',Date.current).where(status: Contract::CREATED).where("start_date <= ? AND end_date >= ? ", Date.current, 3.month.ago.to_date)
  end

  def vendor_contract_list_for(str)
    return [] if str.length < 3
    vendor_ids  =  vendors.where('name like ? OR code like ?' , "#{str}%", "#{str}%").where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE]).map(&:id)
    _contracts  =  vendor_contracts.where(vendor_id: vendor_ids).where(defined_by: ["consignment","truck", "supplementary_service"]).where('suspended_at is null or suspended_at >= ?',Date.current).where(status: Contract::CREATED).where("start_date <= ? AND end_date >= ? ", Date.current, 3.month.ago.to_date)
  end

  def branch_list(annotize=true)
    formatter_proc =  Proc.new { |int| annotize == true ? "Facility|#{int}" : "#{int}" }
    branches.preload(:company).map { |b| [b.full_name_with_code, formatter_proc.call(b.id)] }
  end

  # def vendor_branch_list(annotize=true)
  #   formatter_proc =  Proc.new { |int| annotize == true ? "Facility|#{int}" : "#{int}" }
  #   vendor_branch_list =[]
  #   vendors_minus_self.each { |v| v.branches.each { |b| vendor_branch_list.push([b.full_name, formatter_proc.call(b.id)]) } }
  #   vendor_branch_list
  # end

  def vendor_branch_list(annotize=true)
    formatter_proc =  Proc.new { |int| annotize == true ? "Facility|#{int}" : "#{int}" }
    vendor_ids = vendors.map(&:id) - [self.id]
    vendor_branch_list =[]
    data = Company.where(id: vendor_ids).joins(:facilities).where('facilities.is_address_book = ? OR facilities.is_address_book IS ?', false, nil).where(facilities: { is_booking_address: false }).select('facilities.id, facilities.name AS facility_name, facilities.code, facilities.pin, facilities.city, facilities.state, facilities.company_id, companies.code AS company_code, companies.name AS company_name')
    data.each do |record|
      full_name = if record.company_code.present?
                    "#{record.company_name}(#{record.company_code}): #{record.facility_name}"
                  else
                    "#{record.company_name}: #{record.facility_name}"
                  end

      vendor_branch_list.push([full_name, formatter_proc.call(record.id)])
    end
  end

  def primary_customer_branch_list(annotize=true, hold_check=false)
    return @primary_customer_branch_list if @primary_customer_branch_list.present?
    @primary_customer_branch_list = []
    formatter_proc =  Proc.new { |int| annotize == true ? "Facility|#{int}" : "#{int}" }
    _facilities = Facility.joins(company: :vendor_relationships).where("company_relationships.vendor_id = ? AND is_primary_customer = ?", self.id, true)
    _facilities = _facilities.joins("LEFT JOIN `holds` ON `holds`.`entityable_id` = `companies`.`id` AND `holds`.`entityable_type` = 'Company'").where("holds.entityable_id is null")  if hold_check
    _facilities.select('facilities.id, facilities.code, facilities.name, facilities.pin, facilities.city, facilities.state, facilities.company_id, companies.code as f_company_code, companies.name as f_company_name').each { |b| @primary_customer_branch_list.push([b.f_company_code.present? ? "#{b.f_company_name}(#{b.f_company_code}): #{b.print_name}" : "#{b.f_company_name}: #{b.print_name}", formatter_proc.call(b.id)]) }
    @primary_customer_branch_list
  end

  #This method for to collect all facility list for perticular shipper
  def facility_list_with_full_name
    facilities.preload(:company).map { |b| [b.full_name, b.id] }
  end

  def service_provider_list
    vendors.select('companies.id, companies.code, companies.name, companies.type').select { |v| v.is_a?(ServiceProvider) }.map { |v| v.code.present? ? ["#{v.name}(#{v.code})", v.id] : [v.name,v.id]  }.unshift(['', nil])
  end

  def vendor_minus_self_list
    vendors_minus_self.map { |v| [v.name, v.id] }.unshift(['', nil])
  end

  def vendor_list
    vendors.order(:name).map { |v| [v.name + "(#{v.code})", v.id] }.sort_by(&:first)
  end

  def vendors_minus_self
    vendors - [self]
  end

  def vendors_plus_self
    [self] + vendors
  end

  def vendors_plus_self_list
    vendors_plus_self.map {|v| [v.name + "(#{v.code})", v.id]}
  end

  def first_shipx_customer_vendor
    vendors.select {|v| v.shipx_customer? }.try(:first) if vendors.present?
  end

  def region_coordinate_list(provider=self)
    company = [provider,self].uniq
    regions = company.map(&:regions).flatten
    return [] unless regions.present?
    list = regions.map{|region| ["#{region.name} (#{region.company.name})",region.id] }
  end

  def region_list
    regions.map { |region| [region.name, region.id] }.selectify
  end

  def oda_nsl_region_hash
    oda_nsl_regions = Region.where('company_id = ? AND  region_type = ? AND region_sub_type IN (?)', self.id, Region::PIN, [Region::PINCODE_REGION_ODA, Region::PINCODE_REGION_NSL])
                        .order('id DESC')
                        .joins(:region_details)
                        .select('regions.id, regions.name, regions.region_sub_type, region_details.pincode')
    
    oda_nsl_regions_with_pincodes = oda_nsl_regions.map{|r| {id: r.id, name: r.name, region_sub_type: r.region_sub_type ,pincode: r.pincode } } if oda_nsl_regions.present?
    oda_nsl_region_hash = {oda_nsl_regions: oda_nsl_regions_with_pincodes.presence || [] }
    oda_nsl_region_hash
  end

  def lane_coordinate_list(provider=self)
    if provider.id == self.id
       branch_list + [['--------', nil]] +
        vendor_branch_list + [['--------', nil]] + primary_customer_branch_list
    else
      branch_list + [['--------', nil]] + 
        provider.branches.map {|b| [b.full_name, "Facility|#{b.id}"]}
    end
  end

  def self_and_primary_customer_branch_list
    branch_list(false) + [['---------', nil]] + primary_customer_branch_list(false)
  end

  def customer_company_branches_for_service_order
    self.facilities
  end

  def shipx_customer_vendor_branch_list(annotize=true)
    formatter_proc =  Proc.new { |int| annotize == true ? "Facility|#{int}" : "#{int}" }
    vendor_branch_list =[]
    vendor_list = vendors.where('exists (select 1 from shipx_customers where shipx_customers.company_id = companies.id)')-[self]
    vendor_list.each { |v| v.branches.each { |b| vendor_branch_list.push([b.full_name, formatter_proc.call(b.id)]) } }
    vendor_branch_list
  end

  def service_provider_vendor_list
    vendors.select('companies.id, companies.name').map{|c| [c.name ,c.id] }.unshift(["select", nil])
  end

  def inheritable_contracts(contract=nil,attrs={})
    for_addnl = attrs[:rate_type].to_s == 'additional'

    #  attrs[:_service_type].present? && attrs[:_service_type].split('|')[1] == "Supplementary" ? "supplementary_service" :
    # attrs[:_service_type].present? && attrs[:_service_type].split('|').last == "false"  ? "consignment" : 

    _defined_by  = attrs[:defined_by].presence || contract.try(:defined_by)
    _customer_id = attrs[:customer_id].presence || contract.try(:customer_id)
    _vendor_id   = attrs[:vendor_id].presence || contract.try(:vendor_id)
    _start_date  = attrs[:start_date].present? ? Date.parse(attrs[:start_date]) : contract.try(:start_date)
    _end_date    = attrs[:end_date].present? ? Date.parse(attrs[:end_date]) : contract.try(:end_date)
    contract_id  = contract.try(:id).presence || ''

    if attrs[:contract_type] == CUSTOMER || (_vendor_id == id && (_customer_id != nil || contract.id == nil))
      # _company_group_companies_ids = Company.find_by_id(_customer_id)&.company_groups&.company_ids if _customer_id.present?
      _company_group_companies_ids = Company.find_by_id(_customer_id)&.company_groups&.flat_map(&:company_ids).uniq if _customer_id.present?
      _company_group_companies_ids = _company_group_companies_ids.present? ? (_company_group_companies_ids << nil) : [nil, _customer_id]

      customer_contracts_list = customer_and_general_contracts.
        where('id != ?',contract_id).
        where(status: Contract::CREATED).
        where(defined_by: _defined_by).
        where(customer_id: _company_group_companies_ids.uniq).
        where("start_date <= ? AND end_date = ? ", _start_date, _end_date)

      customer_contracts_list = for_addnl ? customer_contracts_list.where(additional_charge_inherited_from_contract_id: nil) :
        customer_contracts_list.where(inherited_from_contract_id: nil)

      customer_contracts_list.preload(:vendor, :customer, :provided_service_option).select(&:active?)
    else
     general_contracts_list = general_contracts.
      where(status: Contract::CREATED).
      where(defined_by: _defined_by).
      where("start_date <= ? AND end_date = ? ", _start_date, _end_date).
      preload(:customer, :vendor, :provided_service_option).
      select(&:active?)
     vendor_contracts_list = []

     if attrs[:contract_type] == VENDOR
        # _company_group_companies_ids = Company.find_by_id(_vendor_id)&.company_group&.company_ids if _vendor_id.present?
        _company_group_companies_ids = Company.find_by_id(_vendor_id)&.company_groups&.flat_map(&:company_ids).uniq if _vendor_id.present?
        _company_group_companies_ids = _company_group_companies_ids.present? ? (_company_group_companies_ids << nil) : [nil, _vendor_id]
        vendor_contracts_list = vendor_contracts.
          where('id != ?',contract_id).
          where(status: Contract::CREATED).
          where(defined_by: _defined_by).
          where("start_date <= ? AND end_date = ? ", _start_date, _end_date)
          # where(vendor_id: _company_group_companies_ids)

        vendor_contracts_list = for_addnl ? vendor_contracts_list.where(additional_charge_inherited_from_contract_id: nil) :
            vendor_contracts_list.where(inherited_from_contract_id: nil)

        vendor_contracts_list = vendor_contracts_list.preload(:customer, :vendor, :provided_service_option).select(&:active?)
     end
     general_contracts_list + vendor_contracts_list
    end
  end

  def inheritable_contract_list(contract=nil,attrs={})
    _inheritable_contracts = inheritable_contracts(contract, attrs)
    if attrs[:contract_type] == CUSTOMER
      _inheritable_contracts = _inheritable_contracts.map { |gc| ["#{gc.name} (#{gc.try(:customer_name)}) -- #{gc.provided_service_option&.name}", gc.id] }.unshift(['Select Contract', ""])
    elsif attrs[:contract_type] == VENDOR
      _inheritable_contracts = _inheritable_contracts.map { |gc| ["#{gc.name} (#{gc.try(:vendor_name)}) -- #{gc.provided_service_option&.name}", gc.id] }.unshift(['Select Contract', ""])
    else
      _inheritable_contracts = _inheritable_contracts.map { |gc| ["#{gc.name} (ALL) -- #{gc.provided_service_option&.name}", gc.id] }.unshift(['Select Contract', ""])
    end
    _inheritable_contracts
  end

  def self_and_vendor_branch_list
    branch_list(false) + [['---------', nil]] + shipx_customer_vendor_branch_list(false)
  end

  def primary_customer_of(partner)
    partner.vendors.select{|p| primary_customer_ids.include?(p.id)}.map(&:name).join(", ")
  end

  def secondary_customer?(partner)
    cr = CompanyRelationship.find_by_vendor_id_and_customer_id(self.id, partner.try(:id))
    if cr.present?
      cr.is_primary_customer == true ? false : true
    else
      false
    end
  end

  def active_invoices(invoice_type, page=1)
    query = invoice_type == CUSTOMER ? customer_invoices.external : vendor_invoices.external
    # query.where(status: Invoice::DASHBOARD_STATUS_ARRAY).paginate(page: page, per_page: 20)
    statuses = invoice_type == VENDOR && !self.shipx_customer? ? Invoice::CUSTOMER_DASHBOARD_STATUSES : Invoice::DASHBOARD_UNSUBMITTED_STATUS_ARRAY
    query.where(status: statuses).paginate(page: page, per_page: 20)
  end

  def active_reconciliations(invoice_type, page=1)
    query = invoice_type == CUSTOMER ? customer_reconciliations : vendor_reconciliations
    query.where(status: Reconciliation::DASHBOARD_STATUS_ARRAY).order("created_at DESC").paginate(page: page, per_page: 20)
  end

  def find_invoice(invoice_id, invoice_type=CUSTOMER)
    #invoice_type == CUSTOMER ?
    #  customer_invoices.find(:first, :conditions => ["id = ? ", invoice_id]) :
    #  vendor_invoices.find(:first, :conditions => ["id = ? ", invoice_id])
    customer_invoices.find_by_id(invoice_id) || vendor_invoices.find_by_id(invoice_id)
  end

  def invoices_tabnav_required?
    @invoices_tabnav_required ||= generate_customer_invoices && generate_self_billing_invoices
    #self.is_a?(ServiceProvider) # for now
  end

  def all_customer_company_ids(include_self=false, additional_companies=[], company_group_id=nil)
    if company_group_id.present?
      all_customer_ids = primary_customers.where(company_group_id: company_group_id).pluck(:id)
    else
      all_customer_ids = self.customer_ids
    end
    all_customer_ids = all_customer_ids + shippers_extra_customer_ids if self.is_a?(Shipper)
    all_customer_ids = all_customer_ids + additional_companies if additional_companies.present?
    all_customer_ids.push(self.id) if include_self
    held_ids = Hold.where(entityable_type: 'Company').where(entityable_id: all_customer_ids).pluck(:entityable_id)
    (all_customer_ids - held_ids).uniq
  end
  
  def find_customer_facilities_like(str, address_type = :ship_from, include_self=false, additional_companies=[], company_group_id=nil)
    return [] if str.blank? || str.size < 3

    all_customer_ids = all_customer_company_ids(include_self, additional_companies, company_group_id)
    all_customer_ids += shipx_customer.hub_companies.pluck(:id) if shipx_customer.present?
    

    query = Facility.where(company_id: all_customer_ids).eager_load(:company)
    query = case address_type
            when :ship_to then query.where(is_ship_to_address: true)
            when :ship_from then query.where(is_ship_from_address: true)
            else query
            end

    exact = query.where('companies.code = ? OR facilities.code = ?', str, str).limit(100).all
    partial = query.where('companies.name LIKE ? OR companies.code LIKE ? OR facilities.code like ?', "#{str}%", "#{str}%", "#{str}%").limit(100).all
    exact + (partial - exact)
  end

# This method is only called from one place and does not need closer_to_facility logic
# Commenting out on Mar/31/2022. Should remove the code later
# 
#  # Too heavy auto-complete method..
#  def find_customer_facilities_like(str, closer_to_facility_id = nil, address_type = :ship_from, include_self=false, additional_companies=[], company_group_id=nil)
#    return [] if str.blank? || str.size < 3
#    # 'AS' [05May2010]
#    # customer_ids = company_relations.all.collect { |r| r.first_company_id }
#    all_customer_ids = all_customer_company_ids(include_self, additional_companies, company_group_id) + shipx_customer.hub_companies.map(&:id)
#    
#    closer_to_facility = Facility.where(:id => closer_to_facility_id).includes(:coordinate) if closer_to_facility_id.present?
#
#    customer_facilities = []
#    if closer_to_facility_id.present? && closer_to_facility.present? && closer_to_facility.coordinate.present?
#      filtered_customer_ids = Company.where(:id => all_customer_ids).where('companies.name LIKE ? OR companies.code LIKE ?' , "#{str}%", "#{str}%").select(:id)
#      filtered_customer_ids = filtered_customer_ids.map(&:id) # equivalent: array.map {|e| e.id}
#      if filtered_customer_ids.present?
#        customer_facilities = Facility.neighbourhood_facilities(:company_ids => filtered_customer_ids, :coordinate => closer_to_facility.coordinate, :max_distance => 500)
#        # TODO This is a hack to remove all the facilities who are not in same
#        # state as closer_to_facility 
#        closer_to_facility = Facility.find_by_id(closer_to_facility_id) # can this query be avoided?
#        state = closer_to_facility.try(:state)
#        customer_facilities = customer_facilities.select { |f| f.state == state }
#      end
#    else
#      query = Facility.where(company_id: all_customer_ids).where('companies.name LIKE ? OR companies.code LIKE ? OR facilities.code like ?', "#{str}%", "#{str}%", "#{str}%").eager_load(:company)
#      query = case address_type
#              when :ship_to then query.where(is_ship_to_address: true)
#              when :ship_from then query.where(is_ship_from_address: true)
#              else query
#              end
#      customer_facilities = query.limit(1000)
#    end
#    case address_type
#    when :ship_to then customer_facilities.select(&:is_ship_to_address)
#    when :ship_from then customer_facilities.select(&:is_ship_from_address)
#    else customer_facilities
#    end
#  end

  def primary_customer_facilities_like(str, hold_check=false)
    return [] if str.blank? || str.size < 3
    query = primary_customers.eager_load(:facilities)
    query = query.where('companies.name LIKE ? OR companies.code LIKE ? OR facilities.code like ? OR facilities.name like ? OR facilities.city like ?', "#{str}%","#{str}%", "#{str}%", "#{str}%", "#{str}%")
    query = query.preload(:holds) if hold_check
    query = query.preload(facilities: :company)
    query = query.select { |c| !hold_check || c.holds.blank? }
    query.map(&:facilities).flatten
  end

  def find_vendor_facilities_like(str)
    return [] if str.blank? || str.size < 3
    vendor_facilities = []
    all_vendors = vendors.where('companies.name LIKE ? OR companies.code LIKE ? OR facilities.code like ? OR facilities.name like ?', "#{str}%","#{str}%", "#{str}%", "#{str}%").eager_load(:facilities)
    vendor_facilities = all_vendors.collect { |c| c.facilities }.flatten
  end

  def find_ship_to_customer_facilities(ship_from_facility_id=nil)
    #Company.includes(:facilities).find(customer_ids + (self.is_a?(Shipper) ? shippers_extra_customer_ids : []) + [self.id]).map { |c| c.facilities.ship_to_branches }.flatten
    # companies = customer_ids
    # companies += shippers_extra_customer_ids if self.is_a?(Shipper)
    # Facility.where(is_ship_to_address: true).where(company_id: companies.compact).includes(:company, :primary_user).all +
    #   facilities.where(is_ship_to_address: true).includes(:company, :primary_user).all
    if self.is_a?(Shipper)
      customer_facilities.where(is_ship_to_address: true).includes(:company) +
        facilities.where(is_ship_to_address: true).includes(:company) +
        shipper_vendor_facilities.where(is_ship_to_address: true).includes(:company)
    else
      customer_facilities.where(is_ship_to_address: true).includes(:company) +
        facilities.where(is_ship_to_address: true).includes(:company)
    end
  end

  def find_ship_from_customer_facilities
     if self.is_a?(Shipper)
      customer_facilities.where(is_ship_from_address: true).includes(:company) +
        facilities.where(is_ship_from_address: true).includes(:company) +
        shipper_vendor_facilities.where(is_ship_from_address: true).includes(:company)
    else
      customer_facilities.where(is_ship_from_address: true).includes(:company) +
        facilities.where(is_ship_from_address: true).includes(:company)
    end
  end


  def tt?
    self.is_a?(Transtech)
  end

  def contact_emails(include_primary_user=true)
    if @contact_emails.blank?
      array = primary_facility.users.select { |u| u.notify_by_email }.map { |u| u.email }
      array.push(primary_user.try(:email)) if include_primary_user
      @contact_emails = array.uniq.reject(&:blank?)
    end
    @contact_emails
  end

  def invoice_range_inherit_from_facility_list
    facilities.where(is_invoice_facility: true).where(invoice_range_inherited_from_facility_id: nil).map { |f| [f.name, f.id] }.unshift(["--Select facility--", nil])
  end

  def facility_list
    facilities.map { |f| [f.name, f.id] }.unshift(["--Select facility--", nil])
  end

  def facility_list_except(facility=nil)
    facility&.id.present? ?
    facilities.where('id != ?',facility&.id).map{|f| [f.facility_name_and_code, f.id]}.unshift(["--Select facility--", nil]) :
    facilities.map{|f| [f.facility_name_and_code, f.id]}.unshift(["--Select facility--", nil])
  end

  def update_email_and_sms_attributes(user_id_list, user_ids_for_notify_email, user_ids_for_notify_sms)
    all_user_ids = users.map { |u| u.id }
    user_ids = user_id_list.select { |uid| all_user_ids.include?(uid.to_i) }
    unless user_ids.empty? # Bad way of doing it.
      User.where(:id => user_ids).update_all(:notify_by_email => false, :notify_by_sms => false) 
    end
    user_ids = user_ids_for_notify_email.select { |uid| all_user_ids.include?(uid.to_i) } # Just trying to be cautious
    user_ids = user_ids.map { |uid| uid.to_i }
    unless user_ids.empty?
      User.where(:id => user_ids).update_all(:notify_by_email => true) 
    end

    user_ids = user_ids_for_notify_sms.select { |uid| all_user_ids.include?(uid.to_i) } # Just trying to be cautious
    user_ids = user_ids.map { |uid| uid.to_i }
    unless user_ids.empty?
      User.where(:id => user_ids).update_all(:notify_by_sms => true) 
    end
  end

  def is_mediator_for?(customer_id)
    customer_id.present? && customer_relationships.where(:customer_id => customer_id, :is_vendor_an_intermediary => true).first.present?
  end

  def find_ship_to_facilities_like(str)
    return [] if str.blank? || str.length < 3
    facilities.where('LOWER(name) LIKE ?', "#{str}%").where(:is_ship_to_address => true).all
  end

  def find_ship_from_facilities_like(str)
    return [] if str.blank? || str.length < 3
    facilities.where('LOWER(name) LIKE ?', "#{str}%").where(:is_ship_from_address => true).all
  end

  def should_notify_on_event?(notification_master_record, role_type, company_role_type, channel)
    ens = event_notification_subscriptions.where(:notification_master_record_id => notification_master_record, 
                                                 :role_type => role_type, 
                                                 :company_role_type => company_role_type).first
    ens.present? && ens.notify_by_channel?(channel)
  end

  def can_manage_procurements
    @can_manage_procurements ||= subscribed_company_privileges.detect { |s| s.company_privilege.name == 'manage_procurements' }
  end

  def serving_facilities(origin_facility, destination_facility, 
                           origin_coordinate, destination_coordinate, possible_serving_facilities=nil,
                           only_ship_from=false, only_ship_to=true, deliver_from_pickup_for_same_state=false,current_user=nil,shipper=nil, origin_pin = nil, destination_pin = nil)
    pickup_branch_id  = pickup_branch(origin_facility, origin_coordinate, possible_serving_facilities, only_ship_from,current_user,shipper, origin_pin)
    in_pickup_branch_id = deliver_from_pickup_for_same_state ? pickup_branch_id : nil
    delivery_branch_id = delivery_branch(destination_facility, destination_coordinate, origin_coordinate, in_pickup_branch_id, only_ship_to, destination_pin).presence || pickup_branch_id
    [pickup_branch_id, delivery_branch_id]
  end

  def closest_facility(coordinate, max_distance, amongst_these = nil, check_ship_from=false, check_ship_to=false, check_state=false )
    return if coordinate.blank? || coordinate.lat.blank?
    begin
      start_time = Time.current
      return if coordinate.blank?
      #coordinate.ensure_geocode # safeguard
      t_closest_facility = nil
      t_closest_facility_distance_to_coordinate = max_distance # Some big number

      if amongst_these.blank?
        amongst_these = neighbourhood_facilities(coordinate, max_distance)
      end

      amongst_these.each do |facility|
        if facility.coordinate.present?
          facility_distance_to_coordinate = facility.coordinate.p2p_distance_to(coordinate)
          if t_closest_facility_distance_to_coordinate > facility_distance_to_coordinate
            next if check_ship_from && !facility.is_ship_from_address
            next if check_ship_to && !facility.is_ship_to_address
            next if check_state && facility.state != coordinate.state
            t_closest_facility = facility
            t_closest_facility_distance_to_coordinate = facility_distance_to_coordinate
          end
        end
      end
      t_closest_facility
    ensure
      end_time = Time.current
      logger.debug("closest_facility -" + (end_time - start_time).to_s)
    end
  end

  def closest_facility_in_state(coordinate, max_distance, amongst_these = nil, check_ship_from=false, check_ship_to=false)
    closest_facility(coordinate, max_distance, amongst_these, check_ship_from, check_ship_to, check_state=true)
  end

  def neighbourhood_facilities(coordinate, max_distance)
    return Facility.neighbourhood_facilities({:company_id => id, :coordinate => coordinate, :max_distance => max_distance})
  end

  def has_facility_in_same_state?(coordinate, check_ship_from=false, check_ship_to=false)
    coordinate_state = coordinate.present? ? coordinate.state : ''
    return false if coordinate_state.blank?
    facilities.detect do |f|
      f.state == coordinate_state &&
      (check_ship_from == false || f.is_ship_from_address == true) &&
      (check_ship_to   == false || f.is_ship_to_address == true)
    end.present?
  end

  def customers_like(str)
    return [] if str.blank? || str.size < 3
    selected_companies = customers.where('name like ?', "#{str}%")
  end


  def current_vehicle_availabilities
    vehicle_availabilities.where(:status => VehicleAvailability::DROPDOWN_STATUSES_FOR_VA).where('expiry_date > ?', Time.current).all
  end

  def vehicle_availabilities_dashboard(cu, is_check_in=false)
    active_vehicle_availabilities(cu, is_check_in).all
  end

  def get_company_provided_service_options(so_id)
    if is_a?(ServiceProvider)
      provided_service_options.detect{|pso| pso.service_option_id == so_id}
    else
      subscribed_service_options.detect{|pso| pso.service_option_id == so_id}
    end
  end

  def active_vehicle_availabilities(cu, is_check_in=false)
    if is_check_in
      query = created_vehicle_availabilities.where('is_check_in = ?', true)
    else
      query = created_vehicle_availabilities.where('is_check_in = ? OR is_check_in is null', false)
                                            .where(:status => VehicleAvailability::DROPDOWN_STATUSES << VehicleAvailability::APPROVED)
    end
    query.where('expiry_date > ?', Time.current).order('updated_at DESC')
         .where('available_at_facility_id in (?) OR available_at_city in (?) OR available_at_state in (?)', cu.facilities.map(&:id).uniq, cu.subscribed_cities, cu.subscribed_states)
  end

  def inventory_owners
    ([self] + inventory_owners_without_self).uniq
  end

  def inventory_owners_without_self
    if @inventory_owners_without_self.nil?
      relationships = customer_relationships.where(:is_primary_customer => true, :track_inventory => true).includes(:customer)
      @inventory_owners_without_self = relationships.present? ? relationships.map(&:customer).compact : []
    end
    @inventory_owners_without_self.uniq
  end


  def inventory_owner_list
    @inventory_owner_list ||= inventory_owners.map{|c| [c.name, c.id]}.unshift(['Select', nil])
  end

  def find_drivers_like(str)
    return [] if str.blank? || str.size < 3
    Driver.where(:company_id => self.id).where("name LIKE ?", "#{str}%").all
  end

  def track_inventory_for(other)
    self.id == other.id || inventory_owners.include?(other)
  end

  def adjust_lr_inventory_for(other)
    inventory_owners_without_self.include?(other)
  end

  def allow_draft_consignment?
    return true if defined?(ALLOW_DRAFT_CONSIGNMENT) && ALLOW_DRAFT_CONSIGNMENT
  end

  def auto_generate_consignment?
    return true if defined?(ALLOW_DRAFT_CONSIGNMENT) && ALLOW_DRAFT_CONSIGNMENT
  end

  def self_and_vendor_list(params = nil)
    list = params.present? && params["company_id"].present? ? [self] : [self] + vendors.select('companies.id, companies.name, companies.code').order(:name)
    list.map { |v| [v.name + "(#{v.code})", v.id] }.uniq
  end

  def self_and_vendor_list_without_shipx_customer
    ([self] + vendors.order(:name).collect{|a| a if !a.shipx_customer?}.flatten.compact).map {|s| [s.name, s.id]}
  end

  def lr_primary_service_provider_list
    # self and any of the primary customers who is an SP. Default is self
    @lr_primary_service_provider_list ||= ([self] + primary_customers.where(type: "ServiceProvider")).map { |c| [c.name, c.id] if c.is_a?(ServiceProvider)}.compact.uniq
    #@lr_primary_service_provider_list ||= ([self] + primary_customers).map { |c| [c.name, c.id] if c.is_a?(ServiceProvider)}.compact.uniq
  end

=begin
  def privilege_groups_list
    if @privilege_groups_list.nil?
      @privilege_groups_list = privilege_groups.map{|pg| [pg.name, pg.id]}
      @privilege_groups_list << [SYSTEM_PRIVILEGE_GROUP_NAME, SYSTEM_PRIVILEGE_GROUP_ID]
    end
    @privilege_groups_list
  end
=end

  def privilege_groups_list(current_company=nil)
    privilege_group_list = privilege_groups.map{|pg| [pg.name, pg.id]}
    if (!current_company.nil? && current_company.id != self.id )
      privilege_group_list = privilege_group_list +  current_company.privilege_groups.map {|pg| [pg.name, pg.id]} 
    end
    privilege_group_list << [SYSTEM_PRIVILEGE_GROUP_NAME, SYSTEM_PRIVILEGE_GROUP_ID]
  end

  def associated_companies_list(current_company=nil,primary_user=nil)
    companies = associated_companies
    companies += current_company.associated_companies unless self == current_company
    existing_company_ids = primary_user.linked_users.map(&:company_id) if primary_user.present?
    companies = companies.reject { |c| existing_company_ids.include?(c.id) } if existing_company_ids.present?
    companies.uniq.map {|c| [c.name, c.id] }.unshift(['Select Company', nil])
  end

  def billing_cycle_for(customer_id)
    customer_relationships.find_by_customer_id(customer_id).try(:billing_cycle) if customer_id
  end

  def generate_all_self_billing_invoices
    return unless generate_self_billing_invoices
    transport_orders  = outgoing_lrs.where(*lr_invoice_conditions) + 
                          challans.where(*challan_invoice_conditions)
    transport_orders.map { |to| to.generate_invoice_offline }
  end

  def next_invoice_reference(facility=nil)
    invoice_reference_range_lists = invoice_reference_range_list(NumericRange::RANGE_TYPE_INVOICE_REFERENCE, [facility])
    NumericRange.next(invoice_reference_range_lists)
  end

  def next_vendor_invoice_reference(facility=nil)
    invoice_reference_range_lists = invoice_reference_range_list(NumericRange::RANGE_TYPE_VENDOR_INVOICE_REFERENCE, [facility])
    NumericRange.next(invoice_reference_range_lists)
  end

  def invoice_reference_range_list(type=nil, facilities=[])
    return [] if type.blank?
    query = type == NumericRange::RANGE_TYPE_INVOICE_REFERENCE ? invoice_reference_ranges : vendor_invoice_reference_ranges
    fids = [facilities.compact.map { |f| f.invoice_range_inherited_from_facility_id.presence || f.id }.uniq.compact, nil].flatten
    ranges = query.where(facility_id: fids, is_disabled: false).all
    _ranges = ranges.select { |r| r.facility_id.present? }.presence || ranges
    _ranges.sort_by { |r| [fids.index(r.facility_id), r.priority.to_i] }
  end

  def next_customer_note(facility=nil)
    customer_note_range_lists = customer_or_vendor_range_lists(NumericRange::RANGE_TYPE_CUSTOMER_NOTE, [facility])
    NumericRange.next(customer_note_range_lists)
  end

  def next_vendor_note(facility=nil)
    vendor_note_range_lists = customer_or_vendor_range_lists(NumericRange::RANGE_TYPE_VENDOR_NOTE, [facility])
    NumericRange.next(vendor_note_range_lists)
  end

  def customer_or_vendor_range_lists(type=nil, facilities=[])
    return [] if type.blank?
    fids = [facilities.compact.map { |f| f.invoice_range_inherited_from_facility_id.presence || f.id }.uniq.compact, nil].flatten
    query = type == NumericRange::RANGE_TYPE_CUSTOMER_NOTE ? customer_note_ranges : vendor_note_ranges
    ranges = query.where(facility_id: fids, is_disabled: false).all
    _ranges = ranges.select { |r| r.facility_id.present? }.presence || ranges
    _ranges.sort_by { |r| [fids.index(r.facility_id), r.priority.to_i] }
  end

  def generate_and_set_code
    primary_customer = self.try(:vendor_relationships).present? ?  
                       self.try(:vendor_relationships).detect{|a| a.vendor_id == parent_company.to_i && a.is_primary_customer} : true
    
    existing_company = Company.where(name: name).detect(&:system_generated_code)
    
    valid_range = TranstechHelper.valid_code_ranges(type, parent_company,:generation)
    
    return nil unless primary_customer.present?
    return nil unless valid_range.present?
    return nil if code.present?
    return nil if is_secondary.present?
    
    errors.add(:base, "Company already exists.") if existing_company.present?

    self.code = TranstechHelper.generate_company_code(valid_range) 
    self.system_generated_code = true if code.present?

    errors.add(:base, "Range Limit is over for Code generation.") unless self.code.present?
    
  end

  def regenerate_new_code
    valid_range = TranstechHelper.valid_code_ranges(type, parent_company,:generation)
    errors.add(:base, "Code Range is not defined.") unless valid_range.present?
    if code.present? && system_generated_code? && regenerate_code == "1"
      valid_range = TranstechHelper.valid_code_ranges(type, parent_company,:generation)
      self.code = TranstechHelper.generate_company_code(valid_range) 
    end
  end

  def extended_validation_on_create
    ExtensionManager.call_extension(:validate_company_on_create, participants_for_create_update_validations, company: self, user: get_current_user)
  end

  def extended_validation_on_update
    return unless self.changed? && self.changes.present?
    ExtensionManager.call_extension(:validate_company_on_update, participants_for_create_update_validations, company: self, user: get_current_user)
  end

  def get_current_user
    return unless Company.respond_to?(:stamper_class) && Company.stamper_class.respond_to?(:stamper)
    User.find_by_id(Company.stamper_class.stamper) if Company.stamper_class.stamper.present?
  end


  def validate_eway_bill_process_requirement
    return if eway_bill_process_requirement.blank? || EwayApi.valid_process_requirement?(eway_bill_process_requirement)
    errors.add(:base, "Invalid EWay bill process requirement")
  end

  def validate_time_zone
    return if read_attribute(:time_zone).blank? || ActiveSupport::TimeZone[read_attribute(:time_zone)].present?
    errors.add(:timezone, "is invalid")
  end
  
  def validate_code_against_range
    return nil unless code.present?
    return if self.system_generated_code
       code_ranges = TranstechHelper.valid_code_ranges(type, parent_company,:validation)
      if code_ranges.present? && !code_ranges.detect{ |range| range.validate_number(read_attribute(:code))}
        errors.add(:base, "Invalid Code")
      end
  end

  def validate_payment_terms
    return nil unless payment_terms.present?
    parent_company_id = parent_company.is_a?(Company) ? parent_company.try(:id) : parent_company
    _shipx_customer = nil
    if !new_record?
      _shipx_customer = self.shipx_customer
      shipx_customer_clear_cache if _shipx_customer.blank? # calling the shipx_customer method caches blank value
    end

    _company_id = _shipx_customer&.id.presence || parent_company_id
    _valid = CategoryCode.codes_for(CategoryCode::PAYMENT_TERMS, _company_id, true).include?(payment_terms)
    errors.add(:base, "Invalid Payment Term") unless _valid
  end


  def set_payment_terms
    return nil unless payment_terms.present?
    parent_company_id = parent_company.is_a?(Company) ? parent_company.try(:id) : parent_company
    _shipx_customer = nil
    if !new_record?
      _shipx_customer = self.shipx_customer
      shipx_customer_clear_cache if _shipx_customer.blank? # calling the shipx_customer method caches blank value
    end

    company_id = _shipx_customer&.id.presence || parent_company_id
    self.payment_terms = CategoryCode.code_objects_for_name(payment_terms, CategoryCode::PAYMENT_TERMS, company_id).first&.name || self.payment_terms
  end

  def set_lr_invoice_number_uniqueness_by
    return nil unless lr_invoice_number_uniqueness_by.present?
    self.lr_invoice_number_uniqueness_by = CategoryCode.where(category: CategoryCode::LR_INVOICE_NUMBER_UNIQUENESS_BY, name: lr_invoice_number_uniqueness_by.downcase.strip).first.try(:name)
    errors.add(:base, "Invalid Invoice Number Uniqueness columns") if self.lr_invoice_number_uniqueness_by.blank?
  end

  def current_financial_year_range(date=Time.zone.now)
    date = Time.zone.parse(date) if date.is_a?(String)
    _begins = TranstechHelper.operational_parameter_for(self.id, :financial_month_begins)
    if _begins.present?
      start_date = Time.zone.parse(_begins + '-' + date.year.to_s)
      start_date = start_date - 1.year if date.end_of_day < start_date
      end_date = start_date + 1.year - 1.second
      [start_date, end_date]
    else
      []
    end
  end

  def validate_uniqueness_of_gst
    return unless self.new_record? || self.changes['company_group_id'].present?
    return unless self.facilities.present?
    gst_nos = self.facilities.map(&:gst_no).reject(&:blank?).uniq
    return if gst_nos.blank?

    _company = parent_company.presence || self
    _company = Company.find_by_id(_company) unless _company.is_a?(Company)

    _shipx_customer = _company&.shipx_customer
    return unless _shipx_customer.present?

    _shipx_customer&.reload #I am doing this because of caching, its not getting updated properly

    case _shipx_customer.gst_pan_number_validation_type.to_s.downcase
    when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY
      dup_query = Facility.where(gst_no: gst_nos)
      dup_query = dup_query.where('company_id <> ?', self.id) if self.id.present?
      dup_company_names = dup_query.preload(:company).map(&:company_name).uniq if dup_query.exists?
      errors.add(:base, "GST# provided for company is not valid, another company(#{dup_company_names.join(',')}) already exists with this GST#") if dup_query.exists?
    when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY_GROUP
      dup_query = Company.includes(:facilities).where(facilities: {gst_no: gst_nos})
      dup_query = dup_query.where('company_group_id is null or company_group_id <> ?', self.company_group_id) if company_group_id.present?
      dup_query = dup_query.where('facilities.company_id <> ?', self.id) if self.id.present?
      errors.add(:base, "GST# provided is already present for a company(#{dup_query.map(&:name).compact.uniq.join(',')}) in another company group #{dup_query.map{|c| c.company_group&.name}.compact.uniq.join(',')}") if dup_query.exists?
    end
  end

  def validate_uniqueness_of_pan
    return unless self.new_record? || self.changes['company_group_id'].present?
    return unless self.facilities.present?
    tin_nos = primary_facility&.tin.presence || self.facilities.map(&:tin).reject(&:blank?).uniq
    return if tin_nos.blank?
    
    _company = parent_company.presence || self
    _company = Company.find_by_id(_company) unless _company.is_a?(Company)

    _shipx_customer = _company&.shipx_customer
    return unless _shipx_customer.present?

    _shipx_customer&.reload #I am doing this because of caching, its not getting updated properly
    
    case _shipx_customer.gst_pan_number_validation_type.to_s.downcase
    when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY
      dup_query = Facility.where(tin: tin_nos)
      dup_query = dup_query.where('company_id <> ?', self.id) if self.id.present?
      dup_company_names = dup_query.preload(:company).map(&:company_name).uniq if dup_query.exists?
      errors.add(:base, "PAN# is invalid , another company/facility(#{dup_company_names.join(',')}) already exists with this PAN#") if dup_query.exists?
     when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY_GROUP
      dup_query = Company.includes(:facilities).where(facilities: {tin: tin_nos})
      dup_query = dup_query.where('company_group_id is null or company_group_id <> ?', self.company_group_id) if company_group_id.present?
      dup_query = dup_query.where('facilities.company_id <> ?', self.id) if self.id.present?
      errors.add(:base, "PAN# provided is already present for a company(#{dup_query.map(&:name).compact.uniq.join(',')}) in another company group #{dup_query.map{|c| c.company_group&.name}.compact.uniq.join(',')}") if dup_query.exists?
    end
  end

  def invoice_minimum_charges_for(customer_id, facility_id=nil)
    facility_id ? invoice_minimum_charges.for_customer_and_facility(customer_id, facility_id) : 
                                                    invoice_minimum_charges.for_customer(customer_id)
  end

  def vendor_facility_list(from_coordinate=nil)
    vendor_facility_list ||= vendors.map(&:facilities).flatten.compact.sort_by do 
                                |f| from_coordinate ? from_coordinate.p2p_distance_to(f.coordinate) : f.show_name(nil)
                              end.map { |f| [f.show_name(nil), f.id] }
  end

  def mediated_customers
    customer_relationships.where(:is_vendor_an_intermediary => true).includes(:customer).map(&:customer)
  end

  def find_mediated_customers_like(str)
    return [] if str.length < 3
    mediated_customers.select { |c| c.name.match(/^#{str}/i) }.map { |c| [c.name, c.id]}
  end

  def shipx_customer?
    ShipxCustomer.shipx_customer?(self.id)
  end

  def shipx_customer
    # Cached for 24 hours. Careful

    @shipx_customer ||= Company.cache_fetch(expires_in=24.hours, nil, self) do 
      (shipx_customer? && Company.find(self)) ||
        vendors.detect(&:shipx_customer?) ||
        primary_customers.detect(&:shipx_customer?)
    end
    shipx_customer_clear_cache if @shipx_customer.blank?
    @shipx_customer
  end

  def shipx_customers
    # Cached for 24 hours. Careful
    @shipx_customers ||= Company.cache_fetch(expires_in=24.hours, nil, self) do 
      (shipx_customer? && [Company.find(self)].compact.presence) ||
        vendors.select(&:shipx_customer?).presence ||
        primary_customers.select(&:shipx_customer?)
    end
    shipx_customer_clear_cache if @shipx_customers.blank?
    @shipx_customers
  end

  def shipx_customer_clear_cache
    Company.cache_delete('shipx_customer', nil, self)
    Company.cache_delete('shipx_customers', nil, self)
    true #Always returning true in case this is called from any callback
  end

  def name_with_code
    code.present? ? "#{name} (#{code})" : name
  end

   def fetch_non_tracking_task_type_ids
    task_types.joins(:category_code).where('category_codes.name != ?', 'Tracking').pluck(:id)
  end

  def revision_task_type_ids
    task_types.joins(:category_code).where('category_codes.name = ?', 'Revision').pluck(:id)
  end

  def approval_and_execution_task_type_ids
    task_types.joins(:category_code).where('category_codes.name in (?)', ['Approval', 'Execution']).pluck(:id)
  end

  def can_schedule_appointment
    appointment_lead_days.to_f > 0 && appointment_slots.present?
  end

  memoize :vendor_facility_list


  def country_codes
    @country_codes ||= facilities.map(&:country_code).uniq.compact
  end

  def country_code
    @country_code ||= primary_facility.try(:country_code)
  end

  def currency_code
    @currency_code ||= TranstechHelper.currency_code(country_code)
  end

  def currency_subunit
    @currency_subunit ||= TranstechHelper.currency_subunit(country_code)
  end

  # hack. needs a better way
  def default_weight_measure
    (country_codes & ["US"]).present? ? Request::LBS : Request::KGS
  end

  def default_dimension_uom
    (country_codes & ["US"]).present? ? 'feet' : 'cms'
  end

  def page_title
    theme_title || (short_code.presence && short_code + ": " + PAGE_TITLE)
  end

  def theme_title
    theme.presence && THEME_EXTENSIONS[theme].try(:[], "title").presence
  end

  def theme_icon_url
    File.join('/', 'theme', theme, 'favicon.ico')
  end

  def theme_icon_file
    Rails.root.join('public', 'theme', theme, 'favicon.ico')
  end

  def fav_icon
    theme.presence && File.exists?(theme_icon_file) && theme_icon_url
  end

  def require_clustering?
    true # hack
  end

  def password_validator
    password_validator_class(password_scheme).presence || password_validator_class(shipx_customer&.password_scheme).presence ||
      default_password_validator.presence ||
      SimplePasswordValidator
  end

  def lr_ranges_for(purpose=:validation, facilities=[], provided_service_id=nil, customers=[], consignment_type=nil)
    fids = [facilities.compact.map(&:id).uniq.compact, nil].flatten
    psids = [provided_service_id, nil].uniq
    cids = [customers.compact.map(&:id).uniq.compact, nil].flatten
    c_types = [consignment_type, "", nil].uniq
    ranges = lr_ranges.where(facility_id: fids, customer_id: cids, provided_service_id: psids, is_disabled: false, consignment_type: c_types).send("for_#{purpose}")
    
    return [] if ranges.blank?
    _ranges = ranges.select {|r| r.facility_id.present? && r.facility.try(:company_id) != self.id}
    _ranges = ranges.select { |r| r.customer_id.present? } if _ranges.blank?
    _ranges = ranges.select { |r| r.facility_id.present? } if _ranges.blank?
    _ranges = ranges if _ranges.blank?
    _ranges.sort_by { |r| [cids.index(r.customer_id), fids.index(r.facility_id), psids.index(r.provided_service_id), c_types.index(r.consignment_type), r.priority.to_i] }
  end

  def pr_ranges_for(purpose=:generation, facilities=[], provided_service_id=nil, customers=[])
    fids = [facilities.compact.uniq.compact, nil].flatten
    psids = [provided_service_id, nil].uniq

    cids = [customers.compact.map(&:id).uniq.compact, nil].flatten
    #this needs to be changed
    ranges = pickup_request_ranges.where(facility_id: fids, customer_id: cids, provided_service_id: psids, is_disabled: false).send("for_#{purpose}")

    return [] if ranges.blank?
    _ranges = ranges.select {|r| r.facility_id.present? && r.facility.try(:company_id) != self.id}
    _ranges = ranges.select { |r| r.customer_id.present? } if _ranges.blank?
    _ranges = ranges.select { |r| r.facility_id.present? } if _ranges.blank?
    _ranges = ranges if _ranges.blank?
    _ranges.sort_by { |r| [cids.index(r.customer_id), fids.index(r.facility_id), psids.index(r.provided_service_id), r.priority.to_i] }
  end

  def customer_companies_for(company_id, company_code, company_name)
    relatable_companies_for(customers, company_id, company_code, company_name)
  end

  def vendor_companies_for(company_id, company_code, company_name)
    relatable_companies_for(vendors, company_id, company_code, company_name)
  end

  def relatable_companies_for(findable_companies, company_id, company_code, company_name)
    return nil if findable_companies.nil?
    companies = []
    if company_id == self.id ||( company_code.try(:downcase) == self.code.try(:downcase) && company_code.present? ) || company_name.try(:downcase) == self.name.try(:downcase)
      companies << self
    elsif company_id.present?
      companies = findable_companies.where('companies.id = ?', company_id).all
    elsif company_code.present?
      companies = findable_companies.where('companies.code = ?', company_code).all
    elsif company_name.present?
      companies = findable_companies.where('companies.name like ?', company_name.gsub(/["']/, ' ').likefy).all
      companies = companies.select { |c| c.name.upcase == company_name.upcase }.presence || companies
    end
    companies
  end

  def customer_facilities_for(facility_id, facility_code)
    relatable_companies_facilities_for(customers, facility_id, facility_code)
  end

  def vendor_facilities_for(facility_id, facility_code)
    relatable_companies_facilities_for(vendors, facility_id, facility_code)
  end

  def relatable_companies_facilities_for(findable_companies, facility_id, facility_code)
    _facilities = []
    if facility_id.present?
      _facilities = findable_companies.eager_load(:facilities).where('facilities.id = ?', facility_id).map(&:facilities).flatten
    elsif facility_code.present?
      _facilities = findable_companies.eager_load(:facilities).where('facilities.code = ?', facility_code).map(&:facilities).flatten
    end
    _facilities
  end

  def facilities_for(facility_id, facility_code, facility_name)
    _facilities = []
    if facility_id.present?
      _facilities = facilities.where(id: facility_id).includes(:company).all
    elsif facility_code.present?
      _facilities = facilities.where(code: facility_code).includes(:company).all
    elsif facility_name.present?
      _facilities = facilities.where(name: facility_name.strip).includes(:company).all
    end
    _facilities
  end

  def get_customer_and_facility_for(company_id, company_code, company_name, facility_id, facility_code, facility_name)
    companies, _facilities = [], []
    if [company_id, company_code, company_name].map(&:presence).compact.present?
      companies = customer_companies_for(company_id, company_code, company_name).presence || vendor_companies_for(company_id, company_code, company_name)
      return [nil, nil] if companies.blank?
    end

    company = companies.first if companies.size == 1
    if [facility_id, facility_code, facility_name].map(&:presence).compact.present?
      _facilities = company.present? ? 
          company.facilities_for(facility_id, facility_code, facility_name) : 
          customer_facilities_for(facility_id, facility_code).presence || vendor_facilities_for(facility_id, facility_code)
    end
    if company.present?
      return [company, _facilities.first] # all facilities are for same company
    elsif companies.present? && _facilities.present? #multiple comapnies and one or more facilities
      facility_companies = _facilities.map(&:company).uniq
      matching_companies = (facility_companies & companies).uniq

      if matching_companies.size == 1
        _facility = _facilities.detect { |f| f.company_id == matching_companies.first.id }
        return [matching_companies.first, _facility]
      end
    elsif _facilities.present?  # no company and one or more facilities -- no company id, code or name was passed
      facility_companies = _facilities.map(&:company).uniq
      return [facility_companies.first, _facilities.first] if facility_companies.size == 1
    end

    return [nil, nil] # no matching facility for company
  end

  def get_customer_id_for(id_or_code, in_name, consider_current=false)
    return id if consider_current && is_current_company?(id_or_code, in_name) && self.holds.blank?
    valid_customers = customers.where("not exists  (select '1' from holds where entityable_id = companies.id && entityable_type = 'Company')")
    _customers = valid_customers.where('companies.id = ? or companies.code = ?', id_or_code, id_or_code).select('companies.id').all if id_or_code.present?
    _customers = valid_customers.where(name: in_name.strip).select('companies.id').all if _customers.blank? && in_name.present?
    _customers = valid_customers.where('companies.name like ?', "%#{in_name.strip}%").select('companies.id').all if _customers.blank? && in_name.present?
    _customers = valid_customers.where('companies.name like ?', in_name.likefy).select('companies.id').all if _customers.blank? && in_name.present?
    return _customers.first.id if _customers.present? && _customers.size == 1
  end

  def get_primary_customer_id_for(id_or_code, in_name, consider_current=false)
    return id if consider_current && is_current_company?(id_or_code, in_name) 

    _customers = customers.where('company_relationships.is_primary_customer = ?', true).
                  where('companies.id = ? or companies.code = ?', id_or_code, id_or_code).
                  select('companies.id, companies.name').all if id_or_code.present?
    if _customers.blank? && in_name.present?
    _customers = customers.where('company_relationships.is_primary_customer = ?', true).
                   where('companies.name like ?', in_name.likefy).
                   select('companies.id, companies.name').all
        _customers = _customers.select{|c| c.name.to_s.upcase == in_name.to_s.upcase} if _customers.present? && _customers.size > 1
    end

    return _customers.first.id if _customers.present? && _customers.size == 1
  end

  def get_vendor_id_for(id_or_code, in_name, consider_current=false)
    return id if consider_current && is_current_company?(id_or_code, in_name) 

    _vendors = vendors.where('companies.id = ? or companies.code = ?', id_or_code, id_or_code).select('companies.id').all if id_or_code.present?
    _vendors = vendors.where('name like ?', "%#{in_name.strip}%").select('companies.id').all if _vendors.blank? && in_name.present?
    _vendors = vendors.where('name like ?', in_name.likefy).select('companies.id').all if _vendors.blank? && in_name.present?
    return _vendors.first.id if _vendors.present? && _vendors.size == 1
  end

  def attached_vehicle_contracts_for(company_id, type='vendor')
    if company_id.present?
      if type == 'vendor'
        cts = self.vendor_contracts.where(vendor_id: company_id)
      else
        cts = self.customer_contracts.where(customer_id: company_id)
      end
      cts.where(defined_by: Contract::DEFINED_BY_ATTACHED_VEHICLE).all
    else
      []
    end
  end

  def valid_adhoc_attached_vehicle_contract(transport_order)
    return [] if transport_order.blank?
    date = transport_order.try(:transaction_date).try(:to_date)
    cts  = self.customer_contracts.where(customer_id: transport_order.shipper_id, defined_by: Contract::DEFINED_BY_ATTACHED_VEHICLE, is_adhoc: true).valid_for_date(date)
    cts  = cts.where("(attached_vehicle_period = ? OR billing_cycle_period = ?)", Contract::BILLING_CYCLE_PERIOD_DAILY, Contract::BILLING_CYCLE_PERIOD_DAILY)
    cts  = cts.select(:id).map(&:id)
    cts  = RatingRule.where(contract_id: cts).eager_load(:serviced_truck_category, :contract).where("rating_rules.charge_type = ? AND (rating_rules.start_date <= ? AND rating_rules.end_date >= ?) AND serviced_truck_categories.truck_category_id = ?", RatingRule::FREIGHT_CHARGE, date, date, transport_order.truck_category_id).map(&:contract)
    cts  = cts.select{|ct| ct.calendar_id.blank? || ct.calendar.try(:open_on_day?, date.to_time) }
    lane_cts, non_lane_cts = cts.partition(&:lane_id)
    lane_cts.detect{|ct| ct.lane.is_selectable?(transport_order.arc, transport_order.origin_data_for_lane_matching, transport_order.destination_data_for_lane_matching)}.presence || non_lane_cts.last
  end

  def pickup_branch(facility, coordinate, among_these=nil, only_ship_from=false, current_user=nil,shipper=nil, origin_pin = nil)
    pickup_branch_for_facility(facility, only_ship_from) ||
      current_user.try(:pickup_branch_id_for, self) || find_pickup_branch_using_region(facility, coordinate, only_ship_from, origin_pin) ||
      pickup_branch_for_coordinate(coordinate, among_these) || current_user.try(:pickup_branch_id_for_shipper,self,shipper) ||
      primary_facility.try(:id)
  end

  def delivery_branch(facility, coordinate, origin_coordinate, pickup_branch=nil, only_ship_to=true, destination_pin = nil)
    delivery_branch_for_facility(facility, only_ship_to) || find_delivery_branch_using_region(facility, coordinate, only_ship_to, destination_pin) ||
      (pickup_branch.present? && origin_coordinate.try(:state) == coordinate.try(:state) && 
          coordinate.try(:state) == Facility.find_by_id(pickup_branch).try(:state) && pickup_branch) ||
      delivery_branch_for_coordinate(coordinate, origin_coordinate)
  end

  def pickup_branch_for_facility(facility, only_ship_from=false)
    _facilities = only_ship_from ? facilities.ship_from_branches : facilities
    select_branch_for_facility(facility, _facilities) # cannot look for only ship from branches since  linked facility will not be marked as ship from
  end

  def delivery_branch_for_facility(facility, only_ship_to=true)
    _facilities = only_ship_to ? facilities.ship_to_branches : facilities
    select_branch_for_facility(facility, _facilities) # look for only ship to branches
  end

  def find_pickup_branch_using_region(facility, coordinate, only_ship_from, origin_pin = nil)
    _pincode = facility&.pin.presence   || origin_pin.presence || coordinate&.pin
    _city    = facility&.city.presence  || coordinate&.city
    _state   = facility&.state.presence || coordinate&.state

    base_query = ship_from_branches.joins(pickup_region: :region_details)
    base_query = base_query.select('facilities.id as facility_id, regions.id as region_id, regions.region_type')
    query1 = base_query.where(regions: {region_type: Region::PIN}).where(region_details: {pincode: _pincode})
    query2 = base_query.where(regions: {region_type: Region::CITY}).where(region_details: {city: _city, state: _state})
    query3 = base_query.where(regions: {region_type: Region::STATE}).where(region_details: {state: _state})
    eligible_facilities = Facility.find_by_sql([query1, query2, query3].map(&:to_sql).join(" UNION ")).all
    sort_order = [Region::PIN, Region::CITY, Region::STATE]
    facility_id = eligible_facilities.sort_by { |f| sort_order.index(f.region_type) }.first.try(:facility_id)
  end

  def find_delivery_branch_using_region(facility, coordinate, only_ship_to, destination_pin)
    _pincode = facility&.pin.presence   || destination_pin.presence || coordinate&.pin
    _city    = facility&.city.presence  || coordinate&.city
    _state   = facility&.state.presence || coordinate&.state

    base_query = ship_to_branches.joins(delivery_region: :region_details)
    base_query = base_query.select('facilities.id as facility_id, regions.id as region_id, regions.region_type')
    query1 = base_query.where(regions: {region_type: Region::PIN}).where(region_details: {pincode: _pincode})
    query2 = base_query.where(regions: {region_type: Region::CITY}).where(region_details: {city: _city, state: _state})
    query3 = base_query.where(regions: {region_type: Region::STATE}).where(region_details: {state: _state})
    eligible_facilities = Facility.find_by_sql([query1, query2, query3].map(&:to_sql).join(" UNION ")).all
    sort_order = [Region::PIN, Region::CITY, Region::STATE]
    facility_id = eligible_facilities.sort_by { |f| sort_order.index(f.region_type) }.first.try(:facility_id)
  end

  def manifest_range_list
    @manifest_range_list ||= manifest_ranges.where(is_disabled: false).by_facility(nil).sort_by{|r| r.priority.to_i }
  end

  def next_manifest_number
    NumericRange.next(manifest_range_list)
  end

  def consolidate_eway_bill_for(trip_type)
    klass = self.eway_bill_integration_impl
    return nil unless klass.present? && klass.respond_to?(:can_consolidate_for)
    klass.can_consolidate_for(self.id, trip_type)
    # Klass method should returns true || false || nil
  end

  def eway_bill_integration_impl
    begin
      if eway_api_integration_class_name.present?
        (eway_api_integration_class_name.downcase.titleize + 'EwayBillIntegration').constantize
      end
    rescue
      Rails.logger.error("Unknown #{_type.upcase} Integration implementation for #{id}: #{name}")
      nil
    end
  end

  def gps_integration_impl
    begin
      if gps_integration_class.present?
        (gps_integration_class.downcase.titleize + 'GpsIntegration').constantize
      end
    rescue
      Rails.logger.error("Unknown GPS Integration implementation for #{id}: #{name}")
      nil
    end
  end

  def e_invoice_integration_impl
    begin
      if e_invoice_integration_class.present?
        (e_invoice_integration_class.downcase.titleize + 'EInvoiceIntegration').constantize
      end
    rescue
      Rails.logger.error("Unknown E-Invoice Integration implementation for #{id}: #{name}")
      nil
    end
  end

  def route_planning_integration_impl
    begin
      if route_planning_api_integration_class.present?
        (route_planning_api_integration_class.downcase.titleize + 'RoutePlanningIntegration').constantize
      end
    rescue
      Rails.logger.error("Unknown Route Planning Integration implementation for #{id}: #{name}")
      nil
    end
  end

  def digital_signature_adapter_impl
    begin
      if digital_signature_adapter.present?
        (digital_signature_adapter.downcase.titleize + 'DigitalSignatureAdapter').constantize
      end
    rescue
      Rails.logger.error("Unknown #{_type.upcase} Integration implementation for #{id}: #{name}")
      nil
    end
  end

  def active_lr_exists_for_company?(shipper_id)
    self.lrs.where(shipper_id: shipper_id, state: ([Lr::SYNCH_STATUS] + [Lr::REQUEST_RTO]).flatten).exists?
  end

  def plan_trips_for_lane(lane_id, manifest_truck_category_list=[], manifest_date=Time.current, appointment_slot=nil)
    klass = self.route_planning_integration_impl
    return nil unless klass.present? && lane_id.present?
    klass.new(self).plan_routes(lane_id, manifest_truck_category_list, manifest_date, appointment_slot)
  end

  def valid_consignment_by_number(number)
    return nil unless number.present?

    lr = lrs.find_by_number(number)
    if lr.present?
      lr = !lr.closed? ? lr : nil
    end
  end 

  def find_deliverable_consignment_by_number(number)
    return nil unless number.present?
    trs = TransportOrder.uncanceled.where(number: number).
           select { |tr| tr.deliverable_by?(self) }.
           map { |tr| tr.is_a?(Challan) ? tr.requestable : tr }.
           select { |tr| tr.is_a?(Lr) }.uniq
    trs = trs.select { |tr| tr.service_provider_id == self.id  && tr.number == number }.presence || trs if trs.size > 1
    trs = trs.select { |tr| tr.number == number } if trs.size > 1
    trs = trs.select { |tr| tr.service_provider_id == self.id } if trs.size > 1
    trs.size != 1 ? nil : trs.first
  end

  def find_deliverable_consignment_by_id(id)
    return nil unless id.present?
    lrs = Lr.uncanceled.where(id: id).select { |tr| tr.deliverable_by?(self) }.uniq
    lrs.size != 1 ? nil : lrs.first
  end

  def find_pickable_consignment_by_id(id)
    return nil unless id.present?
    lrs = Lr.uncanceled.where(id: id).select{ |tr| tr.pickable_by(self) }.uniq
    lrs.size != 1 ? nil : lrs.first
  end

  def find_consignment_for(number, sp_id)
    query = (id == sp_id) ? lrs : challans_or_outgoing_lrs.where(service_provider_id: sp_id)
    query = query.where(number: number)
    query = query.where("state != (?)", Lr::CANCELED)
    id == sp_id ? query.last : query.last.try(:master_lr)
  end

  def sp_challan_and_consignment(challan_id, lr_id)
    document = service_provider_challans.find_by_id(challan_id)
    consignment = document.fetch_lrs.detect { |lr| lr.id.to_i == lr_id.to_i } if document.present?
    [document, consignment]
  end

  def gps_devices_list
    GpsDevice.where(service_provider_id: vendor_ids).includes(:service_provider).map { |gp| [gp.display_name, gp.id] }
  end

  def allowable_excursions_list
    allowable_excursions.map { |ex| [ex.display_name, ex.id] }.unshift(["Select", nil])
  end

  def eta_from_intransit(current_coordinate, current_time, destination, truck_category_id, distance=0, stop_points=[])
    Rails.logger.info("inside company eta_from_intransit")
    return unless current_coordinate.present? && current_time.present? && 
                      destination.present? && curvature.to_f > 0

    if id == 485033
      avg_speed = average_kms_per_day(truck_category_id)
      Rails.logger.info("inside company eta_from_intransit #{self.name} : #{avg_speed}")
      return unless avg_speed.to_f  > 0
    end

    final_delta = if compute_google_based_eta?
                    origin_latlng = current_coordinate.try(:latlng)
                    destination_latlng = [destination.try(:lat).try(:to_f), destination.try(:lng).try(:to_f)] 
                    stop_points -= destination_latlng
                    distance, trip_details = google_api_distance(origin_latlng, destination_latlng, stop_points)
                    Rails.logger.info("inside if eta_from_intransit distance #{distance} & trip_details #{trip_details.inspect}")
                    return if distance.nil?

                    delta = if [461511, 2].include?(id)
                              if distance > 420
                                delta = distance.to_f / 420 # for days
                                delta = (delta.to_f > 0) ? current_time + delta.to_f.days : nil
                                Rails.logger.info("inside if distance > 420  #{distance} & delta is #{delta}")
                                delta
                              else
                                # if hrs is more then it will be counting in next day
                                delta = distance.to_f / 35 # for hrs
                                delta = distance.to_f / 25 if distance < 50 # for hrs
                                delta = (delta.to_f > 0) ? current_time + delta.to_f.hours : nil
                                Rails.logger.info("inside else distance < 420  #{distance} & delta is #{delta}")
                                delta
                              end
                            else
                              delta = distance.to_f / avg_speed
                              delta = (delta.to_f > 0) ? current_time + delta.to_f.days : nil
                              Rails.logger.info("inside else company #{id} < 420  #{distance} & delta is #{delta}")
                              delta
                            end
                    Rails.logger.info("inside company eta_from_intransit #{self.name} : #{avg_speed}")
                    # delta = delta.ceil()
                    Rails.logger.info("inside if eta_from_intransit final delta is #{delta}")
                    delta
                  else
                    point_distance = current_coordinate.p2p_distance_to(destination)
                    distance = point_distance + distance
                    Rails.logger.info("inside else eta_from_intransit distance #{distance}")
                    delta = distance.to_f * curvature / avg_speed
                    delta = delta.ceil()
                    delta = (delta.to_f > 0) ? current_time + delta.to_f.days : nil
                    delta
                  end

    return final_delta
  end

  def google_api_distance(current_coordinate, destination, stop_points=[])
    total_google_distance = -1
    if current_coordinate.present? && destination.present? && stop_points.size <= 21
        trip_details = MultiDirectionCoder.directions(current_coordinate, destination, stop_points, self.id, optimizeWaypoints=false)
        total_google_distance = trip_details[:total_trip_distances]
    end
    [total_google_distance, trip_details]
  end

  def curvature
    read_attribute(:curvature).presence.to_f
  end

  def time_zone
    shipx_customer? ? read_attribute(:time_zone) || Rails.application.config.time_zone : read_attribute(:time_zone) || shipx_customer&.time_zone || Rails.application.config.time_zone
  end

  def vehicles(page=1)
    Vehicle.joins(:subscribed_vehicles).
      where(SubscribedVehicle.where(company_id: self.id).exists).
      order('subscribed_vehicles.id desc').
      paginate(page: page, per_page: 30)
  end

  def find_vehicle(vehicle_id)
    subscribed_vehicles.where(vehicle_id: vehicle_id).map(&:vehicle).compact.last
  end

  def delete_vehicle(vehicle)
    return unless vehicle.present?
    Company.transaction do
      subscribed_vehicles.where(vehicle_id: vehicle.id).map(&:destroy)
      vehicle.managed_by_company = nil if vehicle.managed_by_company == self
      vehicle.owned_by_company  = nil if vehicle.owned_by_company == self
      vehicle.save! if vehicle.changed?
      true
    end
  end

  def procurement_hold?
    return false if holds.blank?
    true
  end

  def valid_vendors_for_procure(request)
    return [] unless request.present?
    procurement_lane = request.procurement_lane
    lane_service_provider_ids = procurement_lane.lane_service_providers.pluck(:service_provider_id) if procurement_lane.respond_to?(:lane_service_providers)
    # query = vendors.where(state: ACTIVE_STATE)
    query = vendors.where('company_relationships.customer_id != company_relationships.vendor_id AND companies.state = ?', ACTIVE_STATE)


    if lane_service_provider_ids.present?
      query = query.where(id: lane_service_provider_ids)
    else
      origin_state_id = ::State.find_by_name(request.origin_state).try(:id)
      destination_state_id = ::State.find_by_name(request.destination_state).try(:id)
      valid_serviced_states_type_for_pickup = [ServicedState::SERVICE_TYPE_ONLY_PICKUP, ServicedState::SERVICE_TYPE_FULL]
      valid_serviced_states_type_for_delivery = [ServicedState::SERVICE_TYPE_ONLY_DELIVERY, ServicedState::SERVICE_TYPE_FULL]

      query = query.where('exists (select 1 from serviced_states where service_provider_id = companies.id and state_id = ? and service_type in (?))', origin_state_id, valid_serviced_states_type_for_pickup) if origin_state_id.present?
      query = query.where('exists (select 1 from serviced_states where service_provider_id = companies.id and state_id = ? and service_type in (?))', destination_state_id, valid_serviced_states_type_for_delivery) if destination_state_id.present?
    end

    query = query.where('exists (select 1 from serviced_truck_categories where service_provider_id = companies.id and serviced_truck_categories.truck_category_id = ?)', request.truck_category_id) if request.truck_category_id.present?
    if request.service_option_id.present?
      query = query.where('exists (select 1 from provided_service_options pso, provided_services ps where ps.service_provider_id = companies.id and pso.provided_service_id = ps.id and pso.service_option_id = ? and pso.is_disabled = ?)', request.service_option_id, false)
    elsif request.service.present?
      query = query.where('exists (select 1 from provided_services ps where ps.service_provider_id = companies.id and ps.service_id =?)', request.service.try(:id))
    end
    query = query.where("not exists (select 1 from holds where entityable_id = companies.id and entityable_type = 'Company')") # we should use procurement_hold method for this
    query = query.where('not exists (select 1 from shipx_customers where company_id = companies.id)') if self.shipx_customer? && (request.is_ftl_outsourced? || request.respond_to?(:requestable) && request.requestable.is_a?(VehicleOrder))
    query
  end

  def valid_vendors_for_procure_wth_vendor_subscription(request)
    user  = request&.creator
    procured_from_facility_id = request&.creator_shipper_facility_id
    query = valid_vendors_for_procure(request)
    query = query.select { |v| v.subscribed_branches.blank? || v.subscribed_branches.map(&:id).include?(procured_from_facility_id)}
    query
  end

  def valid_vendor_ids_for_procure_wth_vendor_subscription(request)
    valid_vendors_for_procure_wth_vendor_subscription(request).map(&:id)
  end

  def scusubscribed_branches_of_user(user)
    subscribed_branches.where(id: user&.facility_ids)
  end

  def valid_vendor_list_for(request, reject_shipx_custs=false, from_create_challa_now = false)
    sps  = from_create_challa_now ?  Company.where(id: valid_vendor_ids_for_procure_wth_vendor_subscription(request)) : valid_vendors_for_procure(request)
    list = sps.blank? ? [] : sps.preload([{:facilities => :primary_user}, :lr_ranges]).map{|sp| ["#{sp.name}(#{sp.code}) (#{sp.primary_user.try(:contact_details)})", sp.id, {"data-autogen-lr-number" => request.auto_generate_lr_number?(sp), "data-shipx-customer" => sp.shipx_customer?, "data-fleet-owner" => sp.is_fleet_owner?}] }
    list.reject{|x,y,z| z['data-shipx-customer'] == true} if reject_shipx_custs
    list.unshift(["Select", nil, {"data-autogen-lr-number" => true }])
  end

  def valid_vendor_list_with_name_id(request)
    sps  = valid_vendors_for_procure(request)
    list = sps.blank? ? [] : sps.preload([{:facilities => :primary_user}]).map{|sp| ["#{sp.name}(#{sp.code}) ", sp.id] }
    list.unshift(["Select", nil])
  end

  # def valid_vendor_list_for(request) # we can delete this ( by senthil 19 Apr 2018 )
  #   sps = []
  #   if request.present?
  #     sps = vendors.preload(:holds).where(state: ACTIVE_STATE)
  #     sps = sps.where('exists (select 1 from facilities where company_id = companies.id and facilities.state = ?)', request.origin_state)
            
  #     if request.truck_category_id.present?
  #       sps = sps.where('exists (select 1 from serviced_truck_categories where service_provider_id = companies.id and serviced_truck_categories.truck_category_id = ?)', request.truck_category_id)
  #     end

  #     if request.service_option_id.present?
  #       sps = sps.where('exists (select 1 from provided_service_options pso, provided_services ps where' +
  #                  ' ps.service_provider_id = companies.id and pso.provided_service_id = ps.id' +
  #                  ' and pso.service_option_id = ?)', request.service_option_id)
  #     elsif request.service.present?
  #       sps  = sps.where('exists (select 1 from provided_services ps where' +
  #                         ' ps.service_provider_id = companies.id and ps.service_id =?)', request.service.try(:id))

  #     end
  #   end

  #   sps.select{|s| !s.procurement_hold? }.map{|sp| ["#{sp.name}(#{sp.code}) (#{sp.primary_user.try(:contact_details)})", sp.id,
  #                {"data-autogen-lr-number" => sp.auto_generate_lr_number?([request.try(:origin_facility),
  #                Facility.find_by_id(sp.pickup_branch(request.origin_facility, request.origin_coordinate, nil))],
  #                request.try(:requestable).is_a?(Lr) ? request.try(:requestable).try(:provided_service_option).try(:provided_service_id) : nil)
  #                }]}.unshift(["Select", nil, {"data-autogen-lr-number" => true }])
  # end

  def theme_list
    Dir["#{Rails.root.join('public', 'theme')}/*.js"].map{ |f| File.basename f.gsub('.js','')}.sort.map{|t| [t.titleize, t]}.selectify
  end

  def find_driver(driver_id)
    subscribed_drivers.where(driver_id: driver_id).map(&:driver).compact.last
  end

  def delete_driver(driver)
    return unless driver.present?
    subscribed_drivers.where(driver_id: driver.id).map(&:destroy)
  end

#  def customer_branches(type="primary", customer_ids=[], check_customer=false)
#    return [] if customer_ids.blank? && check_customer
#
#    _branches_list = []
#    if type.downcase == "facility" || type.downcase == "secondary"
#      _customers = (type.downcase == "facility" ? primary_customers : secondary_customers)
#      _customers = _customers.select{|r| customer_ids.include?(r.id)} if check_customer
#      _customers.each { |c| c.branches.each { |b|
#        _branches_list.push(b) 
#        }
#      }
#    else
#      _branches_list = primary_customers
#    end
#    _branches_list
#  end
   

#  def vendor_branches(vendor_ids=[],check_vendor=false)
#    return [] if vendor_ids.blank? && check_vendor
#
#    _branches_list = []
#    _customers = vendors
#    _customers = _customers.select{|r| vendor_ids.include?(r.id)} if check_vendor
#    _customers.each { |c| c.branches.each { |b| _branches_list.push(b) }}
#    _branches_list
#  end

  def customer_companies(type='all')
    case type
    when 'primary' then primary_customers
    when 'secondary' then secondary_customers
    else customers
    end
  end

  def customer_branches(type='all')
    query = Facility.joins('inner join companies ON companies.id = facilities.company_id').
              joins('inner join company_relationships on company_relationships.customer_id = companies.id').
              where('company_relationships.vendor_id = ?', self.id)
    query = case type
            when 'primary' then query.where('company_relationships.is_primary_customer = ?', true)
            when 'secondary' then query.where('company_relationships.is_primary_customer = ?', false)
            end
    query
  end

  def vendor_branches
    query = Facility.joins('inner join companies ON companies.id = facilities.company_id').
              joins('inner join company_relationships on company_relationships.vendor_id = companies.id').
              where('company_relationships.customer_id = ?', self.id).
              where('company_relationships.customer_id <> company_relationships.vendor_id')
    query
  end

  def hub_branches
    query = Facility.joins('inner join companies ON companies.id = facilities.company_id').
              joins('inner join hub_company_relationships on hub_company_relationships.hub_company_id = companies.id').
              where('hub_company_relationships.vendor_id = ?', self.id).
              where('hub_company_relationships.hub_company_id <> hub_company_relationships.vendor_id')
    query
  end


  def create_partner_service_option(service_id, curr_company)
    Company.transaction do
      @provided_service = provided_services.new(service_id: service_id)
      pso = curr_company.provided_services.where(service_id: service_id).first.provided_service_options
      pso.each do |pso|
        @provided_service.provided_service_options.build(:service_option_id => pso.try(:service_option_id))
      end
      @provided_service.save
    end
  end

  def pan_number
    primary_facility.try(:tin)
  end

  def gst_number
    primary_facility.try(:gst_no)
  end

  def rejected_vehicle?(vehicle)
    vehicle = Vehicle.find_by_id_or_number(vehicle) if vehicle.is_a?(Fixnum) || vehicle.is_a?(String)
    subscribed_vehicles.where(vehicle_id: vehicle).last.try(:rejected?) if vehicle.is_a?(Vehicle)
  end

  def company_name_list_like(str)
    return [] if str.length < 3
    Company.where("name LIKE ?", "#{str}%").all
  end

  def autocomplete_data
    { id: id, name: name, value: name }
  end

  def truck_categories
     if self.respond_to?(:subscribed_truck_categories)
       subscribed_truck_categories
     elsif self.respond_to?(:serviced_truck_categories)
       serviced_truck_categories
     end
  end

  def appointment_slots_for(lr, time=Time.now)
    return [] if lr.blank? || !lr.is_a?(Lr) || appointment_slots.blank? || lr.provided_service_option.try(:calendar).blank? || lr.provided_service_option.try(:calendar).try(:not_working?)
    limit, days, num = (appointment_lead_days.to_i > 0 ? appointment_lead_days.to_i : 1), [], 0
    while num < limit
      date = time + num.days
      lr.provided_service_option.try(:calendar).try(:open_on_day?, date) ? days << date : limit += 1
      num += 1
    end
    return days if days.blank?
    days.map{|time| appointment_slots.map{|as| {id: as.id, company: as.company.try(:name), date: time.to_date, name: as.name.try(:titleize), is_active: as.is_active?(time)}}.uniq.compact }.flatten.uniq.compact
  end

  def active_appointment_slots(provided_service_option=nil)
    return [] if provided_service_option.try(:calendar).blank? || provided_service_option.try(:calendar).try(:not_working?)
    time=Time.now
    limit, days, num = (appointment_lead_days.to_i > 0 ? appointment_lead_days.to_i : 1), [], 0
    while num < limit
      date = time + num.days
       provided_service_option.try(:calendar).try(:open_on_day?, date) ? (days << date) : (limit += 1)
      num += 1
    end
    return days if days.blank?
    slots = days.map{|time| appointment_slots.map{|as| {id: as.id, company: as.company.try(:name), date: TranstechHelper.notify_date_without_time(time), name: as.name.try(:titleize), is_active: as.is_active?(time)}}.uniq.compact }.flatten.uniq.compact
    slots.flatten.select{ |h| h[:is_active] == true} 
  end

  def self_and_facilities_payment_accounts
    all_accounts = []
    payment_accounts.each {|pa| all_accounts.push ( {owner_name: name, secondary_owner_name: nil, payment_account: pa } ) }  
    facilities.includes(:payment_accounts).each { |f| f.payment_accounts.each { |pa| all_accounts.push ( { owner_name: name, secondary_owner_name: f.facility_name_and_code, payment_account: pa } ) } }
    all_accounts
  end

  def self_and_facilities_payment_accounts_list(only_active=false)
    _accounts = self_and_facilities_payment_accounts
    _accounts = _accounts.select { |h| h[:payment_account]&.active? } if only_active
    _accounts.map{ |h| pa = h[:payment_account]; ["#{h[:secondary_owner_name].presence || h[:owner_name]} (#{pa.display_payment_account})", pa.id] }.select_dropdown("Account")
  end

  def vendor_and_facilities_payment_accounts
    all_accounts = []
    _vendor_ids = (vendors.joins(:payment_accounts).pluck('companies.id') + vendors.joins(facilities: :payment_accounts).pluck('companies.id')).uniq
    vendors.where(id: _vendor_ids).preload(:payment_accounts, facilities: :payment_accounts).each do |v|
      v.payment_accounts.each { |pa| all_accounts.push({owner_name: v.name, secondary_owner_name: nil, payment_account: pa } ) }
      v.facilities.each { |f| f.payment_accounts.each { |pa| all_accounts.push ( { owner_name: v.name, secondary_owner_name: f.facility_name_and_code, payment_account: pa } ) } } 
    end
    all_accounts
  end

   def vendors_and_facilities_ledgers
    ledgers = []
    _vendor_ids = (vendors.joins(:ledgers).pluck('companies.id') + vendors.joins(facilities: :ledgers).pluck('companies.id')).uniq
    vendors.where(id: _vendor_ids).preload(:ledgers, facilities: :ledgers).each do |v|
      v.ledgers.each { |l| ledgers.push({owner_name: v.name, secondary_owner_name: nil, ledger: l }) if l.company_id == self.id}
      v.facilities.each { |f| f.ledgers.each { |l| ledgers.push ({owner_name: v.name, secondary_owner_name: f.facility_name_and_code, ledger: l } ) if  l.company_id == self.id } } # Could have used ledgers_owned_by_company but this seems to be better by not making query complicated.
    end
    ledgers.compact.uniq
  end

  def customers_and_facilities_payment_accounts
    all_accounts = []
    _customer_ids = (customers.joins(:payment_accounts).pluck('companies.id') + customers.joins(facilities: :payment_accounts).pluck('companies.id')).uniq
    customers.where(id: _customer_ids).preload(:payment_accounts, facilities: :payment_accounts).each do |c|
      c.payment_accounts.each { |pa| all_accounts.push({owner_name: c.name, secondary_owner_name: nil, payment_account: pa} ) }
      c.facilities.each { |f| f.payment_accounts.each {|pa| all_accounts.push ( {owner_name: c.name, secondary_owner_name: f.facility_name_and_code, payment_account: pa } ) } }
    end
    all_accounts
  end

  def customers_ledgers
    ledgers = []
    customers.joins(:ledgers).preload(:ledgers).each {|c| c.ledgers.each { |l| ledgers.push ({owner_name: c.name, ledger: l } ) if l.company_id == self.id } }
    ledgers.compact.uniq
  end

  def facilities_ledgers
    ledgers = []
    facilities.joins(:ledgers).preload(:ledgers).each {|c| c.ledgers.each { |l| ledgers.push ({owner_name: c.name, ledger: l } )} }
    ledgers.compact.uniq
  end

  def drivers_payment_accounts
    all_accounts = []
    drivers.joins(:payment_accounts).preload(:payment_accounts).uniq.each { |d| d.payment_accounts.each { |pa| all_accounts.push ({owner_name: "#{d.name} (#{d.mobile_number})", payment_account: pa } ) } } 
    all_accounts
  end

  def drivers_ledgers
    ledgers = []
    drivers.joins(:ledgers).preload(:ledgers).uniq.each {|d| d.ledgers.each { |l| ledgers.push ({owner_name: "#{d.name} (#{d.mobile_number})", ledger: l } ) if l.company_id == self.id} }
    ledgers.compact.uniq
  end

  def active_payment_accounts
    payment_accounts.where(active: true)
  end

  def active_payor_payment_accounts
    payment_accounts.where(active: true, can_pay_from: true)
  end

  def active_payee_payment_accounts
    payment_accounts.where(active: true, can_receive_into: true)
  end

## Shipx customer company will never have ledgers. So, we are filtering vendor or customer ledgers for this shipx_customer. company is not self. 

  def ledgers_owned_by_company(company)
    ledgers.where(company_id: company.id)
  end

  def active_ledgers_owned_by_company(company)
    ledgers_owned_by_company(company).where(active: true)
  end

  def active_ledgers(company)
    active_ledgers_owned_by_company(company)
  end

  def active_ledgers_for_type(company, type)
    active_ledgers(company).where(ledger_type: type)
  end

  def active_facility_ledgers_for_type(type)
     facilities.joins(:ledgers).where(ledgers: {active: true, ledger_type: type}).compact.uniq.map(&:ledgers).flatten
  end

  def associated_service_options
    case self
    when ServiceProvider then provided_service_options
    when Shipper then subscribed_service_options
    else []
    end
  end

  def all_associated_services
    case self
    when ServiceProvider then all_provided_services
    when Shipper then all_subscribed_services
    else []
    end
  end

  def associated_service_for(provided_service)
    provided_service = ProvidedService.find_by_id(provided_service) if !provided_service.is_a?(ProvidedService)
    return nil unless provided_service.present?
    return provided_service if provided_service.service_provider_id == self.id
    all_associated_services.detect { |as| as.service_id == provided_service.service_id }
  end

  def subscribed_charge_types_for(provided_service)
    associated_service_for(provided_service).try(:subscribed_charge_types) || []
  end

  def self.default_sms_notifier_class
    klass_name = Rails.application.config.shipx_sms_integration_class_name
    @notifier ||= klass_name.presence && TranstechHelper.get_class(klass_name).presence
  end

  def sms_notifier_class
    if sms_integration_class.present?
      (sms_integration_class.downcase.titleize + 'SmsIntegration').constantize
    end
  end
  
  def facility_list_with_code_and_gst_no
    facilities.select(&:is_invoice_facility?).map { |f| ["#{f.name}(#{f.code})--#{f.gst_no}", f.id] }.unshift(["--Select facility--", nil])
  end

  def facility_list_with_code
    facilities.select(&:is_invoice_facility?).map { |f| ["#{f.name}(#{f.code})", f.id] }.unshift(["--Select facility--", nil])
  end
  
  def search_consignment_by_number(number)
    return nil unless number.present?
    trs = TransportOrder.uncanceled.where(number: number).
            map { |tr| tr.is_a?(Challan) ? tr.requestable : tr }.
            select { |tr| tr.is_a?(Lr) }
    filter_lr_by_number(trs)
  end

  def search_package_items_by_label(number)  
    trs = PackageItem.where(label: number).map(&:lr).compact.uniq.reject(&:canceled?)
    filter_lr_by_number(trs)
  end

  def filter_lr_by_number(trs=[])
    trs.map{|tr| [tr, tr.outsourced_from_lr, tr.outsourced_lr]}.flatten.compact.uniq.select{|tr| tr.service_provider_id == self.id }
  end

  def find_valid_customer_internal_order(attrs={})
    query = customer_internal_orders.where(status: InternalOrder::OPEN)
    query = query.where(attrs) if attrs.present?
    query
  end

  def custom_document_url
    Rails.application.config.custom_docs.urls[self.id]
  end

  def eway_process_required?
    Rails.application.config.eway_bill_process_enabled && EwayApi.eway_process_required?(self.eway_bill_process_requirement)
  end

  def find_or_create_provision_period_for(date=Date.today)
    pp = provision_periods.where(active: true).where("? BETWEEN start_date AND end_date", date).last
    if pp.blank?
      start_date, end_date = provision_dates_per_period(date)
      pp = provision_periods.create(active: true, status: ProvisionPeriod::CREATED, start_date: start_date.beginning_of_month, end_date: end_date.end_of_day)
    end
    pp
  end

  def provision_dates_per_period(date=nil)
    date = Date.today if date.blank?
    case provision_cycle_period
    when PROVISION_CYCLE_PERIOD_MONTHLY
      start_date = date.change(day: provision_cycle_starting_date.presence || 1)
      [start_date, start_date.next_month - 1.day]
    else []
    end
  end

  def primary_customers_list_with_codes
    @primary_customers_list_with_codes ||= primary_customers.select('companies.id, companies.code, companies.name').map { |c| c.code.present? ? ["#{c.name}(#{c.code})", c.id] : [c.name,c.id] }.unshift(['', nil])
  end

  def auto_book_against_dedicated_ba?
     [AUTO_BOOK_PROCUREMET_REQUIRED, AUTO_BOOK_PROCUREMENT_IF_CONTRACT].include?(self.auto_book_procurement)
  end

  def auto_book_against_dedicatd_ba_always?
    self.auto_book_procurement == AUTO_BOOK_PROCUREMET_REQUIRED
  end

  def auto_book_against_dedicated_ba_if_contract?
    self.auto_book_procurement == AUTO_BOOK_PROCUREMENT_IF_CONTRACT
  end

  def can_create_provision?(date=Date.today)
    date.present? && provision_dates_per_period.present?
  end

  def translation_templates_for_reconciliation
    import_translation_headers.where(import_type: "Reconciliation").map{|t| [t.template_name, t.id]}.unshift(["Select", nil])
  end

  def destroy
    self.facilities.map{|f| f.company_destroy = true }
    super
  end

  def original_customers
    primary_customers.select('companies.id, companies.code, companies.name').map{|c| [ c.code.present? ? "#{c.name}(#{c.code})" : c.name ,c.id ] }
  end

  def requires_ewb_transfer?
    allow_ewb_ownership_transfer? && primary_facility.gst_no.present?
  end

  def vendors_for_service(service_options, user)
    service_options = [service_options].flatten.compact
    suppl_service_ids = service_options.select { |so| so.service&.is_supplementary_service? }.map(&:service_id).uniq
    ps_ids = ProvidedServiceOption.where(service_option_id: service_options.map(&:id)).pluck(:provided_service_id).uniq if service_options.present?
    return [] unless ps_ids.present?

    psl = ProvidedService.where(id: ps_ids, service_provider_id: self.vendor_ids).preload(service_provider: :subscribed_branches)
    partners = psl.select { |ps| !suppl_service_ids.include?(ps.service_id) || ps.provided_to_customer? }.map(&:service_provider).compact.uniq
    partners = partners.select { |v| v.subscribed_branches.blank? || [v.subscribed_branches.map(&:id) & user.facility_ids].flatten.present? }
    partners
  end

  def vendor_list_for_service(service_name, user)
    service_options = ServiceOption.includes(service: :service_category).select{ |so| so.full_name == service_name }
    vendors_for_service(service_options, user).map { |v| [v.name, v.name] }.unshift(["Select", nil])
  end

  def initiate_xapian_reindex_for_relationship
    if SidekiqWorker.is_worker_active?(InitiateXapianReindexWorker)
      Rails.logger.info("▶ Sidekiq active - queuing InitiateXapianReindexWorker for Company(#{self.id})")
    
      InitiateXapianReindexWorker.perform_async(
        self.class.name,
        self.id
      )
    else
      Rails.logger.info("🔁 Sidekiq inactive - falling back to Delayed Job for Company(#{self.id})")
      send_later(:initiate_xapian_reindex_for_relationship_offline)
    end    
  end

  def default_tds_percentage
    default_tds&.name
  end

  def fetch_customer_contract_list_for_bulk_recompute(customer_id)
    _contracts  =  contracts.where(customer_id: customer_id).where(defined_by: Contract::DEFINED_BY_OPTIONS).where('suspended_at is null or suspended_at >= ?',Date.current).where(status: Contract::CREATED).where("start_date <= ? AND end_date >= ? ", Date.current, 3.month.ago.to_date)
  end

  def fetch_vendor_contract_list_for_bulk_recompute(vendor_id)
    _contracts  =  vendor_contracts.where(vendor_id: vendor_id).where(defined_by: Contract::DEFINED_BY_OPTIONS).where('suspended_at is null or suspended_at >= ?',Date.current).where(status: Contract::CREATED).where("start_date <= ? AND end_date >= ? ", Date.current, 3.month.ago.to_date)
  end

  def get_recomputable_tos(type, number, shipper_id, service_provider_id, _action_side)
    tos = []
    case type.upcase 
    when 'LR'
      lr = find_deliverable_consignment_by_number(number)
      lr = (lr&.requestable.presence || lr) if lr&.shipper_id == self.id
      tos = lr&.shipper_id == shipper_id ? [lr] : [] if lr.present?
    when 'TRIP'
      ms    = manifests.where(number: number, service_provider_id: service_provider_id)
      tos   = ms.map(&:trip_order).select{|m| m&.shipper_id == shipper_id} if ms.present?
    when 'AVO', 'VEHICLE', 'ATTACHEDVEHICLEORDER', 'ATTACHEDVEHICLE'
      v = Vehicle.where(registration_number: number).last
      if v.present?
        query = AttachedVehicleOrder.joins(:attached_vehicle)
        query = query.where('attached_vehicles.vehicle_id = ?', v.id)
        query = query.where('attached_vehicles.service_receiver_id = ? AND attached_vehicles.service_provider_id =?', shipper_id, service_provider_id)
        tos = query.where('vehicle_arrived_at >= ?  ', 1.year.ago).readonly(false)
      end
    when 'SSO', 'SUPPLEMENTARYSERVICEORDER'
      if _action_side == "CUSTOMER"
        tos = SupplementaryServiceOrder.customer_bills_by_number(number, shipper_id)
      elsif _action_side == "VENDOR"
        tos = SupplementaryServiceOrder.vendor_bills_by_number(number, service_provider_id)
      end
    when  'VO', 'VEHICLEORDER'
      vo = VehicleOrder.where(number: number)
      tos = vo.where(service_provider_id: service_provider_id, shipper_id: shipper_id) if vo.present?
    when  'CHALLAN'
      tos = Challan.where(number: number, shipper_id: shipper_id, service_provider_id: service_provider_id)
    end
   tos&.compact&.flatten.reject{|to| TransportOrder::EXCLUDE_STATUS_LIST_FOR_BULK_RECOMPUTE.include?(to.status) }
  end

  def active_payment_tid_list
    payment_tids.where(is_active: true).map{|tid| [tid.name, tid.id]}.selectify
  end

  def can_edit_facility?(facility)
    return true unless facility.service_provider_facility.present?
    return true if facility&.company_id == self.id

    sp_facility = facility.service_provider_facility
    sp_facility.company.shipx_customer? && sp_facility.company_id == self.id
  end

  def average_kms_per_day(truck_category_id)
    # note:
    # previously code: truck_category_id.blank? && default_average_kms_per_day.blank? Because of this condition, it was not taking the company’s default_average_kms_per_day. so changed || to this &&
    return if truck_category_id.blank? && default_average_kms_per_day.blank?
    ServicedTruckCategory.where(service_provider_id: self.id, truck_category_id: truck_category_id).includes(:truck_category).first.try(:average_kms_per_day) ||
      default_average_kms_per_day.to_f
  end


  def generate_pdf_and_send_email(email_ids, current_company, current_user, file_type="ZIP", attachment_as_link=false, lr_numbers)
    if file_type == "ZIP"
      generate_pdf_as_zip_and_send_email(email_ids, current_company, current_user, attachment_as_link, lr_numbers)
    else
      generate_combined_pdf_and_send_email(email_ids, current_company, current_user, attachment_as_link, lr_numbers)
    end
  end

  protected

  def eta_based_on_validity
    if !Company::ETA_BASED_ON.include?(eta_based_on)
      errors.add(:eta_based_on, "Invalid")
    end
  end

  def validate_consignor_address_type
    if !Company::CONSUMER_ADDRESS_TYPE.include?(consignor_address_type)
      errors.add(:consignor_address_type, "Invalid")
    end
  end

  def validate_consignee_address_type
    if !Company::CONSUMER_ADDRESS_TYPE.include?(consignee_address_type)
      errors.add(:consignee_address_type, "Invalid")
    end
  end

  def pickup_branch_for_coordinate(coordinate, among_these=nil)
    closest_branch_to_coordinate(coordinate, among_these, same_state=false, check_ship_from=true, check_ship_to=false)
  end

  def delivery_branch_for_coordinate(coordinate, origin_coordinate)
    same_state = origin_coordinate.try(:state) == coordinate.try(:state)
    closest_branch_to_coordinate(coordinate, among_these=nil, same_state, check_ship_from=false, check_ship_to=true)
  end

  def select_branch_for_facility(facility, branches)
    return nil unless facility.present?
    (branches.include?(facility) && facility.id) || 
      (facility.service_provider_facility.present? && branches.include?(facility.service_provider_facility) && facility.service_provider_facility.id)
  end

  def closest_branch_to_coordinate(coordinate, among_these=nil, same_state=false, check_ship_from, check_ship_to)
    return nil unless coordinate.try(:lat).present?
    closest_facility(coordinate, 500, among_these, check_ship_from, check_ship_to, same_state).try(:id)
  end

  def is_current_company?(id_or_code, in_name)
    (id_or_code.present? && [id, code].include?(id_or_code)) ||
      (in_name.present? && name.match(Regexp.new(in_name.to_s.strip.gsub(/[()*\[\]\\^$]/, '.').gsub(/\s+/, "\\s+"), true)))
  end

  def upcase_company_name_and_strip_code
    if name.present?
      self.name = normalize_name(name).try(:upcase)
    end
    self.code = code.present? ? code.strip.presence : nil
  end

  def default_password_scheme
    Rails.application.config.shipx_default_password_scheme.strip
  end

  def default_password_validator
    password_validator_class(default_password_scheme) if default_password_scheme.present?
  end

  def password_validator_class(scheme)
    return nil unless scheme.present?
    klass_name = scheme.downcase.titleize + "PasswordValidator"
    TranstechHelper.get_class(klass_name)
  end

  # NOTE in a nested form if user is created first, then self.facility is blank, that case is handled in company model.
  def update_company_id_in_first_user
    u = self.primary_facility.present? ? self.primary_facility.users.first : nil
    if u.present? && u.company_id.blank?
      u.update_attribute(:company_id, self.id)
    end
  end

  # NOTE in a nested form if user is created first, then self.facility is blank, that case is handled in company model.
  def update_company_id_in_users
    _facilities = Facility.where(:company_id => id).includes(:owned_users)
    company_user_ids = _facilities.map do |f|
      f.owned_users.select { |u| u.company_id.blank? }.map {|u| u.id } 
    end.flatten
    if company_user_ids.present?
      User.where(:id => company_user_ids).update_all(:company_id => self.id)
    end
  end

  def update_facility_code
    if self.system_generated_code?
      self.try(:facilities).each_with_index do |fc, index|
       unless fc.code.present?
        fc.code = self.code + "-#{index + 1}"
        fc.system_generated_code = true
       end
      end
    end 
  end
  
  def lr_invoice_conditions
    Array.new.tap do |conditions|
      conditions[0] = "state = ? AND shipper_id != service_provider_id AND invoice_id IS NULL"
      conditions << Lr::DELIVERED
    end
  end

  def challan_invoice_conditions
    Array.new.tap do |conditions|
      conditions[0] = "state in (?) AND shipper_id != service_provider_id AND invoice_id IS NULL"
      conditions << [Lr::DELIVERED, Lr::CREATED]
    end
  end

  # This is not required as we dont need to index all related companies when a company change.
  def initiate_xapian_reindex
    return if self.shipx_customer?
    all_companies = []
    all_companies << self.customer_relationships.map{ |cr| cr.customer }.compact if customer_relationships.present?
    all_companies << self.vendor_relationships.map{ |vr| vr.vendor }.compact if vendor_relationships.present?
    if all_companies.present?
      all_companies.flatten.each do |c|
        if SidekiqWorker.is_worker_active?(CompanyXapianMarkNeedsIndexWorker)
          Rails.logger.info("Company---initiate_xapian_reindex---CompanyXapianMarkNeedsIndexWorker---")
          CompanyXapianMarkNeedsIndexWorker.perform_async(c.id)
        else
          Rails.logger.info("Company---initiate_xapian_reindex---DelayedJob---")
          c.send_later(:xapian_mark_needs_index)
        end
      end
    end
  end

  def initiate_xapian_reindex_for_relationship_offline
    return if self.shipx_customer?
    stmt = ActiveRecord::Base.send(:sanitize_sql_array, ["insert into acts_as_xapian_jobs (action, model, model_id) (select 'update', 'CompanyRelationship', id from company_relationships where customer_id = ? or vendor_id = ? )", self.id, self.id ] )
    connection.execute(stmt)
    #(self.customer_relationships + self.vendor_relationships).map{|cr| cr.xapian_mark_needs_index}
  end

  def file_permission_hack
    self.logo.queued_for_write.values.map { |f| File.chmod(436, f.path) }
  end

  #--- Email Multiple Lrs starts ----#

  def find_eligible_lrs_to_email(lr_numbers, user )
    _lrs = TransportOrder.where(number: lr_numbers, type: "Lr").where('consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ? OR service_provider_id = ?',user&.company&.id, user&.company&.id,user&.company&.id, user&.company&.id).uncanceled
  end



  def generate_pdf_as_zip_and_send_email(email_ids, current_company, current_user, attachment_as_link=false, lr_numbers)
    attachments = Hash.new

    lrs = find_eligible_lrs_to_email(lr_numbers, current_user)
    stringio = Zip::OutputStream.write_buffer do |zio|
      Naturally.sort_by(lrs, :number).each do |lr|
	Rails.logger.info("LP908:: inside loop lr: #{lr.inspect}")
	next if lr.unconfirmed? || lr.canceled? || !lr.can_print_lr? || lr.first_step_common_errors(true).present?
        lr.generate_barcode
        print_template_name = lr.print_template(current_company)
        file_name ="#{lr.number}.pdf"
        companies = [lr.original_shipper_id, lr.shipper_id, lr.service_provider_id].compact

        attachments[file_name] = PdfHelper.generate_pdf(print_template_name, lr.print_xml, companies, lr.provided_service_name)

        zio.put_next_entry(file_name)
        zio << attachments[file_name]
      end
    end
    stringio.rewind
    binary_data = stringio.sysread
    zip_name = "LR Prints " + Time.now.to_i.to_s + rand(100).to_s + ".zip"

    if attachment_as_link
      if lrs.present?
        generate_or_update_lrs_attachment_and_send_email(zip_name, binary_data, email_ids, current_user)
      else
        send_email_for_invalid_lrs(email_ids, current_user)
      end
    else
      email_subject = "LR Prints"
      if lrs.present?
         content = email_content("email_multiple_lrs", lrs)
         NotificationMailer.mail_with_attachments(self,email_ids, email_subject, content, {zip_name => binary_data}).deliver!
      else
         content = email_content("email_invalid_lrs", lrs) 
         NotificationMailer.mail_with_attachments(self,email_ids, email_subject, content).deliver!     
      end
    end
  end

  def email_content(template_base_name, lrs, attachment_uri=nil)
    company_ids = self.id
    template = TemplateHelper.template(EMAIL, template_base_name, company_ids)
    ShipX::Xslt.new(template).apply_to(emailbody_xml(nil, attachment_uri, lrs))
  end

  def emailbody_xml(event=nil, attachment_uri=nil, lrs)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('attachment-uri', attachment_uri) if attachment_uri.present?
      op[:builder].tag!('lr-numbers', lrs.map(&:number).join(',')) if lrs.present?
    end

    to_xml(skip_instruct: true, only: {}, procs: procs, include: {}, root: 'eventable')
  end

  def generate_combined_pdf_and_send_email(email_ids, current_company, current_user, attachment_as_link=false, lr_numbers)
    attachments = Hash.new
    content = ''
    combiner = CombinePDF.new

    lrs = find_eligible_lrs_to_email(lr_numbers, current_user)
    Naturally.sort_by(lrs, :number).each do |lr|
      next if lr.unconfirmed? || lr.canceled? || !lr.can_print_lr? || lr.first_step_common_errors(true).present?
      lr.generate_barcode
      print_template_name = lr.print_template(current_company)
      companies = [lr.original_shipper_id, lr.shipper_id, lr.service_provider_id].compact
      combiner << CombinePDF.parse(PdfHelper.generate_pdf(print_template_name, lr.print_xml, companies, lr.provided_service_name))
    end
    stringio = Zip::OutputStream.write_buffer do |zio|
      file_name = "Multiple LR Prints.pdf"
      zio.put_next_entry(file_name)
      zio << combiner.to_pdf
    end
    stringio.rewind
    binary_data = stringio.sysread
    zip_name = "Multiple LR Prints Consolidated "  + Time.now.to_i.to_s + rand(100).to_s + " PDF.zip"

    if attachment_as_link
      if lrs.present?
         generate_or_update_lrs_attachment_and_send_email(zip_name, binary_data, email_ids, current_user)
      else
         send_email_for_invalid_lrs(email_ids, current_user)
      end
    else
      email_subject = "Consolidated LR Prints"

      if lrs.present?
        content = email_content("email_multiple_lrs", lrs)
        NotificationMailer.mail_with_attachments(self,email_ids, email_subject, content, {zip_name => binary_data}).deliver!
      else
        content = email_content("email_invalid_lrs", lrs) 
        NotificationMailer.mail_with_attachments(self,email_ids, email_subject, content).deliver!     
      end
    end
  end

  def send_email_for_invalid_lrs(email_ids, current_user)
      email_subject = "Multiple LR Prints"
      email_content = email_content("email_invalid_lrs", nil, nil) 
      
      NotificationMailer.mail_with_link_in_body(self, email_ids, email_subject, email_content, nil).deliver

  end

  def generate_or_update_lrs_attachment_and_send_email(zip_name, binary_data, email_ids, current_user)
      zip_file = File.open('/tmp/' + zip_name, "wb")
      zip_file.write binary_data

      attachment = add_or_update_bulk_lrs_zip_attachement(zip_file)
      File.delete(zip_file)

      email_subject = "Multiple LR Prints"
      lrs_attachment_url = lrs_attachment_url(attachment&.document_url)

      email_content = email_content("email_multiple_lrs", nil, lrs_attachment_url) 
      
      NotificationMailer.mail_with_link_in_body(self, email_ids, email_subject, email_content, lrs_attachment_url).deliver
  end

  def add_or_update_bulk_lrs_zip_attachement(file)
    Company.transaction do
      attachment = self.attachments.find_or_create_by_document_type(Attachment::LRS_ZIP)
      attachment.document = file
      attachment.save!
      attachment
    end
  end

  def lrs_attachment_url(attachment_uri)
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, attachment_uri).to_s  if attachment_uri.present? &&  ShipxConfig::CURRENT_HOST_NAME_HTTPS.present?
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
