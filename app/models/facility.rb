class Facility < ActiveRecord::Base
  include TranstechHelper
  include Notifiable
  include TagConcern
  include Xmlable
  include WithScopeConcern

  PRINTER_NONE= 'none'
  PRINTER_LOCAL = 'local'
  PRINTER_SERVER = 'server'
  PRINTER_OPTIONS = [PRINTER_NONE, PRINTER_LOCAL, PRINTER_SERVER]
  AUTO_UNHOLD = 'Auto Release from HOLD due to facility update'
  HOLD_TYPE = "To-Pay"
  

  # stampable

  configure_tag manage_privileges: :manage_facility_tags
  
  audited allow_mass_assignment: true
  has_associated_audits

  belongs_to  :company
  belongs_to  :primary_user,                      :class_name => 'User'
  belongs_to  :facility_category,                 :class_name => 'CategoryCode'
  has_many    :owned_users,                       :class_name => 'User', :foreign_key => 'facility_id'
  has_many    :facility_users 
  has_many    :users,                             :through => :facility_users
  has_one     :coordinate,                        :as => :coordinatable, :dependent => :destroy
  has_many    :internal_orders,                   :foreign_key => 'invoice_facility_id'
  has_many    :received_messages,                 :foreign_key => 'recipient_id'
  has_many    :sent_messages,                     :foreign_key => 'sender_facility_id'
  has_many    :current_branch_pods,               :foreign_key => 'current_branch_id', class_name: "Pod"
  has_many    :expected_branch_pods,              :foreign_key => 'expected_branch_id', class_name: "Pod"
  has_many    :pods,                               :foreign_key => 'pod_branch_id', class_name: "Pod"
  has_many    :deps_incidents,                    :dependent => :destroy

  # NOTE: We can't rename the following to something like
  # service_provider_quote.
  has_many    :pickup_schedules,                  :class_name => 'TripSchedule', :foreign_key => :origin_facility_id, :dependent => :destroy
  has_many    :delivery_schedules,                :class_name => 'TripSchedule', :foreign_key => :destination_facility_id
  has_many    :requests,                          :through => :quote_service_provider_responses
  has_many    :shipper_origin_quotes,             :class_name => 'Request', :foreign_key => 'origin_facility_id'
  has_many    :shipper_destination_quotes,        :class_name => 'Request', :foreign_key => 'destination_facility_id'
  has_many    :shipper_quotes,                    :class_name => 'Request', :foreign_key => 'creator_shipper_facility_id'
  has_many    :quote_service_provider_responses,  :foreign_key => 'serving_facility_id'
  has_many    :service_provider_origin_lrs,       :class_name => 'Lr', :foreign_key => 'serving_facility_at_origin_id'
  has_many    :service_provider_destination_lrs,  :class_name => 'Lr', :foreign_key => 'serving_facility_at_destination_id'
  has_many    :shipper_origin_lrs,                :class_name => 'Lr', :foreign_key => 'consignor_address_id'
  has_many    :shipper_destination_lrs,           :class_name => 'Lr', :foreign_key => 'consignee_address_id'
  has_many    :lr_ranges,     -> { where({:range_type => NumericRange::RANGE_TYPE_LR})},                    :class_name => 'NumericRange',  :dependent => :destroy
  has_many    :manifest_ranges,      -> { where({:range_type => NumericRange::RANGE_TYPE_MANIFEST})},             :class_name => 'NumericRange',  :dependent => :destroy
  has_many    :pickup_request_ranges,     -> { where({:range_type => NumericRange::RANGE_TYPE_PICKUP_REQUEST})},        :class_name => 'NumericRange',  :dependent => :destroy
  has_many    :custom_ranges,       -> { where({:range_type => NumericRange::RANGE_TYPE_CUSTOM})},              :class_name => 'NumericRange',  :dependent => :destroy
  has_many    :locations,                         :dependent => :destroy
  has_many    :monthly_targets,                   :class_name => 'Target', :as => :entity, :dependent => :destroy
  has_many    :inventories#,                       :dependent => :destroy
  has_many    :location_size_codes,               :dependent => :destroy
  has_many    :pickup_calendars,                  :dependent => :destroy
  has_many    :attached_vehicles
  has_many    :zones,                             dependent: :destroy
  has_many    :putaway_preferences,               :dependent => :destroy
  belongs_to  :invoice_facility,:foreign_key => 'invoice_facility_id', :class_name => 'Facility'
  belongs_to  :parent_facility, :foreign_key => 'parent_facility_id', :class_name => 'Facility'
  belongs_to  :area_office,:foreign_key => 'area_office_facility_id', :class_name => 'Facility'
  belongs_to  :regional_office, :foreign_key => 'regional_office_facility_id', :class_name => 'Facility'
  has_many    :payment_accounts,                  :as => :payment_account_entity,  :dependent => :destroy
  has_many    :ledgers,                           :as => :ledgerable, :dependent => :destroy
  has_many    :supplementary_service_orders
  has_many    :invoice_reference_ranges,     -> { where({:range_type => (NumericRange::RANGE_TYPE_INVOICE_REFERENCE)})},     :class_name => 'NumericRange',  :dependent => :destroy
  has_many    :vendor_invoice_reference_ranges, -> { where({:range_type => NumericRange::RANGE_TYPE_VENDOR_INVOICE_REFERENCE})},  :class_name => 'NumericRange',  :dependent => :destroy
  has_many    :customer_note_ranges,   -> { where({:range_type => (NumericRange::RANGE_TYPE_CUSTOMER_NOTE)})},       :class_name => 'NumericRange',  :dependent => :destroy
  has_many    :vendor_note_ranges,    -> { where({:range_type => (NumericRange::RANGE_TYPE_VENDOR_NOTE)})},      :class_name => 'NumericRange',  :dependent => :destroy

  has_many    :subscribed_drivers
  has_many    :seal_ranges,         -> { where({:range_type => NumericRange::RANGE_TYPE_SEAL})},              class_name: "NumericRange",  :dependent => :destroy
  has_many    :events, :as => :eventable,  :dependent => :destroy
  has_many    :message_details, :as => :messageable
  has_many    :holds, as: :entityable, dependent: :destroy
  has_many    :activity_slas, dependent: :destroy
  has_many    :gates,                       :class_name => 'Gate', :foreign_key => 'facility_id', dependent: :destroy
  has_many    :vendor_branch_relationships, :class_name => 'VendorBranchRelationship',   :foreign_key => 'facility_id', :dependent => :destroy
  has_many    :subscribed_vendors,  :through => :vendor_branch_relationships, :source => :subscribed_vendor
  has_many    :payment_tid_relationships, class_name: PaymentTidFacilityRelationship
  has_many    :payment_tids, through: :payment_tid_relationships
  belongs_to  :pickup_region,   :class_name => 'Region', :foreign_key => 'pickup_region_id'
  belongs_to  :delivery_region, :class_name => 'Region', :foreign_key => 'delivery_region_id'
  #=============================================#

  attr_accessor                 :is_created_by_registration_page, :should_not_add_primary_user_to_facility_users, :attr_lat, :attr_lng, :ph_country_code, :parent_company, :holds_list, :company_destroy, :created_for
  accepts_nested_attributes_for :company
  accepts_nested_attributes_for :users, :facility_users
  accepts_nested_attributes_for :owned_users

  validates_presence_of         :city, :message => "should be present"
  validate                      :valid_city_for_state, :if => Proc.new { |l| l.changed? && (l.changes['city'].present? || l.changes['state'].present?) }
  validate                      :presence_of_address_attributes
  validate                      :check_for_valid_gst_number
  #validates_inclusion_of        :state, :in => State.list, :message => "must be selected", :allow_blank => true,
  #                              :if => Proc.new { |f| f.is_branch }
  #validates_inclusion_of        :state, :in => State.list, :message => "must be selected", :if => Proc.new { |f| f.is_address_book }
  validates_presence_of         :state
  validates_inclusion_of        :state, :in => State.list, :message => "must be selected"
  validates_presence_of         :pin, :unless => Proc.new { |f| f.is_created_by_registration_page.present? } 
  validate                      :has_a_valid_facility_category
  validate                      :inventory_param_change_allowed?, :on => :update
  validate                      :has_valid_pin?
  validates_inclusion_of        :printer, in: PRINTER_OPTIONS
  validate                      :validate_payment_terms, if: Proc.new { |r| r.changes['payment_terms'].present? && r.payment_terms.present? }
  validates_uniqueness_of       :code, scope: :company_id, :allow_nil=> true, :if => Proc.new{|f| f.code_changed?}
  
  validate                      :phone_number_format
  validate                      :validate_uniqueness_of_pan, :if => Proc.new{|f| f.tin_changed?}
  validate                      :validate_uniqueness_of_gst, :if => Proc.new{|f| f.gst_no_changed?}
  validate                      :extended_validation_on_create, on: :create
  validate                      :extended_validation_on_update, on: :update
  before_save                   :normalize_city_name
  before_validation             :set_payment_terms, if: Proc.new { |r| r.changes['payment_terms'].present? && r.payment_terms.present? }
  before_validation             :strip_spaces_for_code
  before_validation             :generate_and_set_code
  before_validation             :normalize_state_name, :unless => Proc.new { |f| f.state.blank? }
  before_save                   :give_a_tmp_name_if_empty
  after_save                    :create_or_update_coordinate_offline
  before_save                   :add_primary_user_to_users_if_not_present, :unless => Proc.new { |f| f.should_not_add_primary_user_to_facility_users.present? }
  after_create                  :ensure_primary_user_on_facility
  before_destroy                :clear_subscibed_facilities_cache_on_destroy, :if => Proc.new { |f| f.service_provider_facility.present? }
  after_save                    :clear_subscibed_facilities_cache_on_save, :if => Proc.new { |f| f.new_record? || f.inventory_facility_id_previously_changed? }
  after_save                    :create_serviced_state_for_facility_state, :if => Proc.new { |f| f.new_record? || f.state_previously_changed? }
  after_destroy                 :destroy_serviced_state_for_facility_state
  before_destroy                :check_for_inventory
  before_destroy                :move_users_to_primary_facility_of_company
  before_validation             :sanitize_phone_number, :sanitize_pin
  before_validation             :validate_lat_lang_attributes, on: :update
  before_save                   :set_lat_lng_updated_manually
  before_destroy                :check_for_lane_records
  after_create                  :facility_create_event
  before_update                 :facility_update_event
  after_save                    :reindex_company_xapian, if: Proc.new{|f| f.is_primary? && (f.gst_no_changed? || f.tin_changed?)}

  acts_as_xapian                :texts =>  [:name, :company_name, :city, :state, :code],
                                :terms =>  [[:company_id_to_s, "A", "company"],
                                            [:primary_user_name, "U", "user"]]

  def default_country_code(user=nil)
    ph_country_code.presence ||
      TranstechHelper.get_country_code(phone_number).presence ||
      self.country_code.presence ||
      user.try(:default_country_code)
  end

  def check_for_lane_records
    return true if coordinate.blank?
    lane_exist = Lane.coordinate_lane_record_exists?(coordinate)
    return true unless lane_exist
    raise ShipxException.new("Facility in use, cannot be deleted",self) 
  end

  def phone_number_format
    if phone_number.present? && phone_number_changed?
      prefix = '+' if ph_country_code.blank?
      errors.add(:phone_number, "should be valid") unless TranstechHelper.valid_for_country?([prefix, phone_number].join, ph_country_code)
    end
  end
  def validate_uniqueness_of_pan
    return unless self.is_primary && self.changes['tin'].present?
    return unless self.company.present?
    return if self.tin.blank?

    _company = company&.id.present? && company || company.parent_company
    _company = Company.find_by_id(_company) unless _company.is_a?(Company)
    return unless _company.present?

    _company.shipx_customer_clear_cache if _company.shipx_customer.blank? # calling the shipx_customer method caches blank value
    _shipx_customer = _company.shipx_customer
    return unless _shipx_customer.present?
    _shipx_customer&.reload #I am doing this because of caching, its not getting updated properly

    case _shipx_customer.gst_pan_number_validation_type.to_s.downcase
    when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY
      dup_query = Facility.where(tin: self.tin).where('company_id <> ?', self.company_id)
      dup_company_names = dup_query.preload(:company).map(&:company_name).uniq if dup_query.exists?
      errors.add(:tin, "#{tin} for Company #{company&.name} matches PAN# of another company(#{dup_company_names.join(',')})")  if dup_query.exists?
    when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY_GROUP
      dup_query = Company.includes(:facilities).where(facilities: {tin: self.tin})
      dup_query = dup_query.where('company_group_id is null or company_group_id <> ?', self.company.company_group_id) if self.company.company_group_id.present?
      dup_query = dup_query.where('facilities.company_id <> ?', self.company_id)
      errors.add(:base, "PAN# #{tin} provided is already present for a company(#{dup_query.map(&:name).compact.uniq.join(',')}) in another company group #{dup_query.map{|c| c.company_group&.name}.compact.uniq.join(',')}") if dup_query.exists?
    end
  end

  def validate_uniqueness_of_gst
    return unless self.new_record? || self.changes['gst_no'].present?
    return unless self.company.present?
    return if self.gst_no.blank?

    _company = company&.id.present? && company || company.parent_company
    _company = Company.find_by_id(_company) unless _company.is_a?(Company)
    return unless _company.present?

    _company.shipx_customer_clear_cache if _company.shipx_customer.blank? # calling the shipx_customer method caches blank value
    _shipx_customer = _company.shipx_customer
    return unless _shipx_customer.present?
    _shipx_customer&.reload #I am doing this because of caching, its not getting updated properly

    case _shipx_customer.gst_pan_number_validation_type.to_s.downcase
    when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY
      dup_query = Facility.where(gst_no: self.gst_no).where('company_id <> ?', self.company_id)
      dup_company_names = dup_query.preload(:company).map(&:company_name).uniq if dup_query.exists?
      errors.add(:gst_no, "#{gst_no} matches GST# of another company(#{dup_company_names.join(',')})") if dup_query.exists?
    when Company::GST_PAN_NUMBER_VALIDATION_TYPE_COMPANY_GROUP
      dup_query = Company.includes(:facilities).where(facilities: {gst_no: self.gst_no})
      dup_query = dup_query.where('company_group_id is null or company_group_id <> ?', self.company.company_group_id) if self.company&.company_group_id.present?
      dup_query = dup_query.where('facilities.company_id <> ?', self.company_id)
      errors.add(:base, "GST# #{gst_no} provided is already present for a company(#{dup_query.map(&:name).compact.uniq.join(',')}) in another company group #{dup_query.map{|c| c.company_group&.name}.compact.uniq.join(',')}") if dup_query.exists?
    end
  end

  def reindex_company_xapian
    #self.company&.send(:initiate_xapian_reindex) Not required to reindex all companies related to reindex.
    self.company&.xapian_mark_needs_index # intitiate_xapian_reindex doesn't add job for company itself.
    self.company&.initiate_xapian_reindex_for_relationship
  end

  def extended_validation_on_create
    ExtensionManager.call_extension(:validate_facility_on_create, participants_for_create_update_validations, facility: self, user: get_current_user)
  end

  def extended_validation_on_update
    return unless self.changed? && self.changes.present?
    ExtensionManager.call_extension(:validate_facility_on_update, participants_for_create_update_validations, facility: self, user: get_current_user)
  end

  def get_current_user
    return unless Facility.respond_to?(:stamper_class) && Facility.stamper_class.respond_to?(:stamper)
    User.find_by_id(Facility.stamper_class.stamper) if Facility.stamper_class.stamper.present?
  end


  def participants_for_create_update_validations
    Array.new.tap do |array|
      array << {role: :company, company_id:  self.company&.shipx_customer_id || get_current_user&.shipx_customer&.id}
    end
  end

  def quotes
    requests
  end
  def company_name
    company.try(:name).to_s
  end

  def shipx_customer_id
    shipx_customer&.id
  end

  def name_with_company_name
    self.name + ": " + self.company_name
  end

  def primary_user_name
    primary_user.try(:name).to_s
  end

  def company_id_to_s
    company_id.to_s
  end

  def validate
    # Not counting the beginning +91 or 0, phone number should have 10 digits
    if !self.is_address_book && self.phone_number.present? &&
        self.phone_number.gsub(/\D+/, '').gsub(/^91/, '').gsub(/^0/, '').length != 10
      errors.add(:landline_number, "seems to be incorrect. Please check the number of digits")
    end

#    if true || !ShipxConfig::DEMO
#      if pin.present? && !pin.gsub(/\s+/, '').match(/\A\d{6}\Z/)
#        errors.add(:pin, "should contain 6 digits")
#      end
#    end


    # TODO add a validation to check pin and state combination.

    #unless self.is_address_book || self.pin.blank? || self.pin.gsub(/\s+/, '').match(/(\d){6}/)
    #  errors.add(:pin, "should contain 6 digits")
    #end
  end

  def facility_create_event
    generate_facility_event({event_type: Event::CREATED})
  end


  def facility_update_event
    generate_facility_event({event_type: Event::UPDATED, description: "#{updated_fields} fields are updated."}) if !id_changed? && changed.present? && updated_fields.present?
  end

  def updated_fields
    return nil if changed.blank?
    filter_fields = ["created_at", "updated_at", "creator_id", "updater_id"]
    filter_fields << changes.map{|k,v| k if v.is_a?(Array) && v.compact.join.blank?}.compact.uniq
    fields = changed - filter_fields.flatten
    return nil if fields.blank?
    fields = fields.collect(&:capitalize).join(",")
    fields.length > fields[0..225].length ? fields[0..225] << ".." : fields
  end

  def generate_facility_event(attrs={})
    self.events.build(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence || "#{self.class.name} - #{self.name} #{Event::CREATED}",
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("Facility", attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :reported_by => attrs[:reported_by].presence || nil,
                      :creator_id => self.creator.try(:id),
                      :updater_id => self.creator.try(:id),
                      :occurred_at => attrs[:occurred_at].presence || Time.current).save!
  end

  def event_template_priority_order(company_role_type)
    company.event_template_priority_order(company_role_type)
  end

  def service_user_facilities(event=nil)
    if @service_user_facilities.nil?
      @service_user_facilities = company.service_user_facilities
    end
    @service_user_facilities
  end

  def service_provider_facilities(event=nil)
    if @service_provider_facilities.nil?
      @service_provider_facilities = company.service_provider_facilities
    end
    @service_provider_facilities
  end

  def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :code, :name, :company_id, :company_name, :address_line1, :address_line2, :address_line3, :city, :state, :pin, :primary_user_id, :inventory_facility_id ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :code, :name, :company_id, :company_name, :address_line1, :address_line2, :address_line3, :city, :state, :pin, :primary_user_id, :inventory_facility_id ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def sms_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :code, :name, :company_id, :company_name, :address_line1, :address_line2, :address_line3, :city, :state, :pin, :primary_user_id, :inventory_facility_id ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end
  
  def validate_lat_lang_attributes
    if (self.coordinate.blank? || address_updated?) && !self.lat_lng_updated_manually
      self.attr_lat,self.attr_lng = nil
    end
  end

  def address_lines
    [address_line1, address_line2, address_line3].reject { |e| e.blank? }.join(", ")
  end

  def address
    [name, address_line1, address_line2, address_line3, "#{city} - #{pin}", state].reject { |e| e.blank? }.join(", ")
  end
  
  def short_address
    [address_line1, address_line2, address_line3, "#{city} - #{pin}", state].reject { |e| e.blank? }.join(", ")
  end

  def print_name
    return @print_name if @print_name.present?
    @print_name = (!self.name.blank? ? "#{self.name}, #{self.city}, #{self.state}" :  "#{self.city}, #{self.state}")
    @print_name = @print_name + ", #{self.pin}" if display_pin?
    @print_name
  end

  def print_name_with_code
    return @print_name_with_code if @print_name_with_code.present?
    _str = ""
    _str += "#{self.name}" if name.present?
    _str += "(#{self.code})" if code.present?
    _str += ", " if _str.present?
    @print_name_with_code = _str + "#{self.city}, #{self.state}"
    @print_name_with_code = @print_name_with_code + ", #{self.pin}" if display_pin?
    @print_name_with_code
   end

  def full_name
    @full_name ||= company.try(:code).present? ? "#{company.try(:name)}(#{company.code}): #{print_name}" : "#{company.try(:name)}: #{print_name}"
  end

  def full_name_with_code
    @full_name_with_code ||= company.try(:code).present? ? "#{company.try(:name)}(#{company.code}): #{print_name_with_code}" : "#{company.try(:name)}: #{print_name_with_code}"
  end

  def show_print_name(c_id=nil)
    c_id == company_id ? print_name : full_name
  end

  def show_name(c_id=nil)
    c_id == company_id ? name : "#{company.try(:name)}: #{name}"
  end

  def show_name_with_gst_number(c_id=nil)
    c_id == company_id ? name : gst_no.present? ?  "#{name}(#{code})--(#{gst_no})" : "#{name}(#{code})"
  end

  def city_name
    !self.state.blank? ? "#{self.city}, #{self.state}" : self.city
  end

  def company_and_city_name
    @company_and_city_name ||= "#{company.try(:name)}, #{city}"
  end

  def facility_name_and_code
    @facility_name_code ||= code.present? ? "#{name}(#{code})" : "#{name}"
  end

  def facility_name_with_city_state
    @facility_name_with_city_state ||= "#{code.present? ? code : name}(#{city}, #{state})"
  end

  def primary_facility_user
    @primary_facility_user ||= primary_user
  end

  def shift_users_to_primary_facility
    move_users_to_primary_facility_of_company
  end

  def lat
    coordinate.lat_f if coordinate
  end

  def lng
    coordinate.lng_f if coordinate
  end

  def latlng
    coordinate.try(:latlng)
  end

  def set_coordinate
    if self.coordinate.blank? || coordinate.lat.blank?
      self.create_coordinate(:address_line1 => address_line1, :address_line2 => address_line2,
                             :address_line3  => address_line3, :city => normalize_city_name,
                             :district       => district,
                             :state => normalize_state_name,  :pin => pin)
    end
  end

  def is_branch
    !is_address_book
  end

  def address_updated?
    keys = [:address_line1, :address_line2, :address_line3, :city, :district, :state, :pin]
    keys.each do |key| 
      attribute_name = key.to_s
      if self.send(attribute_name) != self.coordinate.send(attribute_name)
        return true
      end
    end
    false
  end


  def shipx_customer
    @shipx_customer ||= self.company.try(:shipx_customer)
  end

  def contact_user
    @contact_user ||= primary_facility_user || users.first
  end

  def contact_user_name
    contact_user.try(:name)
  end

  def contact_user_phone
    contact_user.try(:mobile_number)
  end
  
  def contact_user_email
    contact_user.try(:email)
  end

  def contact_user_country_code
    contact_user.try(:default_country_code)
  end

  def contact_details(delim="/ ")
    u = contact_user
    [u.try(:name), phone_number.presence || u.try(:mobile_number), u.try(:email)].select(&:present?).join(delim)
  end
  
  # Made it public so that I can call it from controller (as a temp hack)
  # TODO Needs two database updates after create, think of a cleaner way of doing all this.
  def ensure_primary_user_on_facility
    candidate_user = (users.first || owned_users.first) if primary_user_id.blank?
    if candidate_user.present?
      Facility.transaction do
        User.find_by_id(candidate_user.id).try(:update_attribute, :facility_id, self.id) if candidate_user.facility_id.blank? #hack for readonly
        self.update_attribute(:primary_user_id, candidate_user.id)
      end
    end
  end

  def clear_subscibed_facilities_cache_on_destroy
    self.service_provider_facility.users.map(&:subscribed_customer_facilities_clear_cache) if self.service_provider_facility.present?
  end

  def clear_subscibed_facilities_cache_on_save
    return unless new_record? || inventory_facility_id_previously_changed?
    Facility.where(id: inventory_facility_id_change.compact).includes(:users).map(&:users).uniq.flatten.map(&:subscribed_customer_facilities_clear_cache)
  end

  def create_serviced_state_for_facility_state
    company.create_serviced_state(self) if company.is_a?(ServiceProvider)
  end

  def destroy_serviced_state_for_facility_state
    company.destroy_serviced_state(self) if company.is_a?(ServiceProvider)
  end

  def users_to_notify(channel)
    if channel == EMAIL
      users.where(:is_disabled => false).where(:notify_by_email => true).all
    elsif channel == SMS
      users.where(:is_disabled => false).where(:notify_by_sms => true).all
    else
      []
    end
  end

  def data_for_lane_matching
    return @data_for_lane if @data_for_lane.present?
    @data_for_lane = { :facility_id => id, :city => city, :state => state, :pin => pin }
  end

  def geo_location
    return @geo_location if @geo_location.present?
    @geo_location = coordinate.try(:geo_vector)
  end

  def service_provider_facility 
    inventory_facility if inventory_facility.try(:id) != self.id # hack: reuse inventory facility relationship for finding service provider facility
  end

  def inventory_facility
    return @inventory_facility if @inventory_facility.present?
    @inventory_facility = Facility.find_by_id(inventory_facility_id) if inventory_facility_id.present? && id != inventory_facility_id
    @inventory_facility ||= self
  end

  def subscribed_facility_ids
    Facility.where(inventory_facility_id: self.id).map(&:id)
  end

  def subscribed_facility_coordinates_ids
    Facility.where(inventory_facility_id: self.id).includes(:coordinate).map(&:coordinate).compact.map(&:id)
  end

  def inventory_facility_show_name(current_company_id=nil)
    inventory_facility_show_id ? inventory_facility.show_name(current_company_id) : '---'
  end

  def inventory_facility_show_id
    (id.blank? || inventory_facility.id == id) ? nil : inventory_facility.id
  end

  def track_inventory?
    track_inventory && (inventory_facility_id.blank? || id == inventory_facility_id)
  end

  def track_inventory_by_location?
    track_inventory? && track_inventory_by_location
  end

  def inventory_locations
    return @_locations if @_locations
    return @_locations = []  unless track_inventory?
    @_locations = track_inventory_by_location? ? locations.sort_by(&:name).map(&:name) : [Location::SYSTEM_LOCATION]
  end
  
  def inventory_locations_list
    list = inventory_locations.map { |l| [l, l] }
    list.unshift(['Select Location', nil]) if track_inventory_by_location? && list.size != 1
    list
  end

  def shipping_dock_locations
    return @shipping_dock_locations if @shipping_dock_locations
    return @shipping_dock_locations = [] unless track_inventory_by_location?
    @shipping_dock_locations ||= locations.select(&:is_shipping_dock).map(&:name)
  end

  def shipping_dock_locations_list
    list = shipping_dock_locations.map { |l| [l, l]} 
    list.unshift(['Select Location', nil]) if list.size != 1
    list
  end

  def receivable_locations_list
    list = (inventory_locations - shipping_dock_locations).map { |l| [l, l]}
    list.unshift(['Select Location', nil]) if list.size != 1
    list
  end

  def pick_from_location?(location)
    !shipping_dock_locations.include?(location)
  end

  def has_inventory?
    id && Inventory.find_by_facility_id(id).present?
  end

  def effective_invoice_facility
    @effective_invoice_facility ||= invoice_facility.presence || (is_invoice_facility? && self).presence
  end

  def valid_location?(location)
    return false unless track_inventory?
    inventory_locations.include?(location)
  end

  def monthly_target_for(year, month)
    monthly_targets.find_by_year_and_month(year, month)
  end

  def working_days_left_in_month(year=nil, month=nil)
    today = Date.current
    year, month = today.year, today.month unless year && month

    end_date = Date.new(year, month, 1).end_of_month
    begin_date = Date.new(year, month, 1)
    begin_date = today if begin_date < today  # for a future month it will give all working day in that month, for a past month, 0

    return (begin_date .. end_date).select { |d| d.wday % 7 > 0 }.count
  end

  def country_code
    read_attribute(:country_code).presence || State.country_code_for(state)
  end

  def autocomplete_data(is_primary_customer=false, facility_code_required=false)
    _full_name = facility_code_required ? full_name_with_code : full_name
    return { 
      label: _full_name,
      value: company.try(:name),
      id: id,
      name: name,
      company_id: company.try(:id),
      address_line1: address_line1,
      address_line2: address_line2,
      address_line3: address_line3,
      city: city,
      state: state,
      city_and_state: city_and_state,
      pin: pin,
      user_name: contact_user_name,
      user_phone: TranstechHelper.parse_mobile_number(contact_user_phone),
      user_country_code: contact_user_country_code,
      user_normalized_phone: TranstechHelper.normalize_phone(contact_user_phone, false, contact_user_country_code),
      user_email: contact_user_email,
      user_id: contact_user.try(:id),
      is_primary_customer: is_primary_customer,
      is_ship_from: is_ship_from_address?,
      is_ship_to: is_ship_to_address?
    }
  end

  def dashboard_data
    return { 
      id: id,
      name: name,
      company_id: company.try(:id),
      address_line1: address_line1,
      address_line2: address_line2,
      address_line3: address_line3,
      facility_ref1: facility_ref1,
      facility_ref2: facility_ref2,
      facility_ref3: facility_ref3,
      city: city,
      state: state,
      pin: pin,
      attr_lat: lat,
      attr_lng: lng,
      gst_no: gst_no,
      tin: tin
    }
  end

  def city_and_state
    [city, state].compact.join(", ")
  end

  def location_size_codes_list
    location_size_codes.map { |sz| [sz.description, sz.name] }.selectify('Size')
  end

  def get_coordinate
    set_coordinate if coordinate.blank?
    coordinate
  end

  def viewable_audits
    facility_audits =  audits.descending.limit(5)
    last_created_date = facility_audits.present? ? facility_audits.last.try(:created_at) : Date.today
    _association_audits = associated_audits.where("created_at >= ?", last_created_date)
    viewable_audits = (facility_audits + _association_audits).sort_by(&:created_at).reverse
  end

  def is_commercial_hold?
    return false unless self.is_invoice_facility?
    return false if self.holds.blank?
    self.holds.detect{|h|  h.hold_type.hold_type.downcase == 'commercial hold' }.present? || 
      company&.holds&.detect{|h|  h.hold_type.hold_type.downcase == 'commercial hold' }.present?
  end

  def next_manifest_number
    NumericRange.next(manifest_range_list)
  end

  def manifest_range_list
    @manifest_range_list ||= manifest_ranges.where(is_disabled: false).by_facility(self.id).sort_by{|r| r.priority.to_i }
  end

  def next_manifest_number_for(sp_id)
    num = next_manifest_number if company_id == sp_id
    num = service_provider_facility.next_manifest_number if num.blank? && service_provider_facility.try(:company_id) == sp_id
    num
  end

  def self.get_facility_id_for(company_id, id_or_code, in_name)
    return nil unless company_id.present? && (id_or_code.present? || name.present?)

    _facilities = Facility.where(company_id: company_id).where('facilities.id = ? or facilities.code = ?', id_or_code, id_or_code).all if id_or_code.present?
    _facilities = Facility.where(company_id: company_id).where('facilities.name like ?', in_name.likefy).all if _facilities.blank? && in_name.present?
    return _facilities.first.id if _facilities.present? && _facilities.size == 1
  end


  def facility_for(in_company_id, check_city=false)
    ret = self
    if company_id != in_company_id && 
        service_provider_facility.present? && 
        service_provider_facility.company_id == in_company_id && 
        (!check_city || city_matches?(service_provider_facility))
      ret = service_provider_facility
    end
    ret
  end

  def city_matches?(another)
    return false unless another.present?
    city == another.city && state == another.state && pin == another.pin
  end

  def city_coordinate
    @city_coordinate ||= City.find_by_name_and_state(city, state).try(:coordinate)
  end

  def zone_list
    zones.map{ |z| [z.zone, z.zone] }
  end

  def pickup_calendar_for(provided_service_option_id)
    pickup_calendars.where(provided_service_option_id: provided_service_option_id).select(&:pickup_calendar_configured?).first ||
      (company.primary_facility.id != self.id && 
        company.primary_facility.try(:pickup_calendar_for, provided_service_option_id)).presence
  end

  def delivery_calendar_for(provided_service_option_id)
    pickup_calendars.where(provided_service_option_id: provided_service_option_id).select(&:delivery_calendar_configured?).first ||
      (company.primary_facility.id != self.id && 
        company.primary_facility.try(:delivery_calendar_for, provided_service_option_id)).presence
  end

  def state_code
    State.code_for(state)
  end

  def active_payment_accounts
    payment_accounts.where(active: true)
  end

  def active_payor_payment_accounts
    payment_accounts.where(active: true, can_pay_from: true).presence || 
      area_office&.payment_accounts&.where(active: true, can_pay_from: true).presence || 
       regional_office&.payment_accounts&.where(active: true, can_pay_from: true).presence ||
        company&.primary_facility&.payment_accounts&.where(active: true, can_pay_from: true)
  end

  def active_payee_payment_accounts
    payment_accounts.where(active: true, can_receive_into: true).presence || 
      area_office&.payment_accounts&.where(active: true, can_receive_into: true).presence || 
       regional_office&.payment_accounts&.where(active: true, can_receive_into: true).presence ||
        company&.primary_facility&.payment_accounts&.where(active: true, can_receive_into: true)
  end

   def check_for_associated_company(_company)
    return  if _company.blank?
    return  self.id if  self.company == _company
    return  self.service_provider_facility.try(:id) if self.service_provider_facility.try(:company) == _company
   end

## Shipx customer company will never have ledgers. So, we are filtering vendor or customer ledgers for this shipx_customer.

  def ledgers_owned_by_company(company)
    ledgers.where(company_id: company.id)
  end

  def active_ledgers_owned_by_company(company)
    ledgers_owned_by_company(company).where(active: true)
  end

  def active_ledgers(company)
    active_ledgers_owned_by_company(company)
  end

  def area_and_city
    str = ''
    str += address_line3.to_s
    str += address_line2.to_s unless str.present?
    str = str.present? ? "#{str}, #{city}" : "#{city}"
  end

  def generate_and_set_code
    if code.blank? && company_id.present?
      company = Company.find(company_id)
      if company.system_generated_code?
        range = company.try(:facilities).select{|fc| fc.system_generated_code ==true}.size
        self.code =  company.code + "-#{range+1}" if range.present?
        self.system_generated_code = true  if range.present?
      end 
    end
  end

  def print_gst_no_and_code
    @print_name ||= (!self.name.blank? ? "#{self.name}, #{self.city}, #{self.state}(#{self.code})--#{self.gst_no}" : "#{self.city}, #{self.state}(#{self.code})--#{self.gst_no}")
  end

  def full_name_with_gst_and_code
    @full_name ||= company.try(:code).present? ? "#{company.try(:name)}(#{company.code}): #{print_gst_no_and_code}" : "#{company.try(:name)}: #{print_gst_no_and_code}"
  end

  def default_printer_code(printer_code_type)
    @default_printer_code ||= company.category_codes.where(category: CategoryCode::PRINTER_CODE).select{|c| c.reference_1 == printer_code_type && c.reference_2 == code }.first&.name.presence || company.default_printer_code(printer_code_type)
  end

  def build_deps_incidents_with_attrs(deps_incidents_attrs, units=nil, un_known_package_labels=nil, package_labels=nil, deps_images={}, current_user)
    if units.present?
      deps_no_bc_images = JSON.parse(deps_images).select { |key, value| key.start_with? "no_bc_document" } if deps_images.present? 
      _deps = self.build_deps_incident!(deps_incidents_attrs, units, nil, current_user, false, deps_no_bc_images) 
    else
     deps_unidentified_images = JSON.parse(deps_images).select { |key, value| key.start_with? "unidentified" } if deps_images.present?
    _deps = self.build_deps_incident!(deps_incidents_attrs, nil, un_known_package_labels, current_user, false, deps_unidentified_images) if un_known_package_labels.present? 
    if package_labels.present?
       _known_packages = self.fetch_active_lrs_for_package_labels(package_labels, current_user)
       _known_packages.map do |k,v|
         deps_incidents_attrs.store("lr_id",k.id) unless deps_incidents_attrs["lr_id"].present?
         lr_number = Lr.find_by_id(k.id).try(:number)
         package_labels = v
          deps_known_excess_images =  JSON.parse(deps_images).select { |key, value| key.start_with? lr_number } if deps_images.present?
         _deps = self.build_deps_incident!(deps_incidents_attrs, nil, package_labels, current_user, false, deps_known_excess_images)
       end 
    end
  end
  return _deps
  end

  def fetch_active_lrs_for_package_labels(package_labels, current_user)
    _known_packages = {}
      package_labels.reject(&:blank?).each do |pkg|
        lr = Lr.fetch_by_package_label(pkg, current_user.company_id, false )
          if _known_packages.has_key?(lr)
               _known_packages[lr] << pkg 
          else
               _known_packages[lr] = [pkg]
          end 
      end
    return _known_packages.delete_if { |k, v| k.nil? }

  end

  def build_deps_incidents_from_unload_manifest(deps_incidents_attrs, units=nil, un_known_package_labels=nil, package_labels=nil, damaged_package_labels=nil, deps_images={}, trip_scan_complete, current_user)
   Facility.transaction do
     manifest = Manifest.find_by_id_and_service_provider_id(deps_incidents_attrs["manifest_id"], current_user.company.id)
     manifest.manifest_lrs.map{|mlr| mlr.lr.generate_package_items if mlr.lr.package_items.count == 0}

    unless package_labels.present? && un_known_package_labels.present? && damaged_package_labels.present? && units.present?
      manifest.close!(Time.current, nil, self.id) if trip_scan_complete == "true" && manifest.present? && manifest.manifest_lrs.map(&:reload).all?(&:unloaded?) && manifest.auto_close_on_unload?(self.id)
    end

    if un_known_package_labels.present? 
      deps_incidents_attrs.store("incident_type", "Excess" )
      deps_unidentified_images = deps_images.select { |key, value| key.start_with? "unidentified" } if deps_images.present?
      _deps = self.build_deps_incident!(deps_incidents_attrs, nil, un_known_package_labels, current_user, trip_scan_complete, deps_unidentified_images)  
    end

    if units.present?
      deps_incidents_attrs.store("incident_type", "Excess" )
      deps_no_bc_images = deps_images.select { |key, value| key.start_with? "no_bc_document" } if deps_images.present? 
      _deps = self.build_deps_incident!(deps_incidents_attrs, units, nil, current_user, trip_scan_complete, deps_no_bc_images) 
    end

    if damaged_package_labels.present? 
      deps_incidents_attrs.store("incident_type", "Damaged" )
       _known_packages = self.fetch_active_lrs_for_package_labels(damaged_package_labels, current_user)
       _known_packages.map do |k,v|        
         deps_incidents_attrs.store("lr_id",k.id)
         damaged_package_labels = v
         lr_number = Lr.find_by_id(k.id).try(:number)
         deps_damaged_images = deps_images.select { |key, value| key.start_with? lr_number } if deps_images.present? 
         
         _deps = self.build_deps_incident!(deps_incidents_attrs, nil, damaged_package_labels, current_user, trip_scan_complete, deps_damaged_images )
         manifest_lr = manifest.manifest_lrs.detect{|mlr| mlr.lr_id == k.id}
         if manifest_lr.present?
           dmg_deps_inc = manifest.deps_incidents.where(lr_id: k.id, incident_type: DepsIncident::TYPE_DAMAGED).last
           manifest_lr.update_attributes!(units_damaged: dmg_deps_inc.deps_incident_details&.count) if dmg_deps_inc.present?
         end
       end 
    end  

    if package_labels.present?
       _known_packages = self.fetch_active_lrs_for_package_labels(package_labels, current_user)

       _known_packages.map do |k,v|
         deps_incidents_attrs.store("lr_id",k.id)
        
         a = manifest.get_appropriate_service_provider_facility(current_user)
         manifest_lr = manifest.manifest_lrs.detect{|mlr| mlr.lr_id == k.id} if deps_incidents_attrs["manifest_id"].present?
         check_user = manifest.check_user_access(a, manifest_lr, 'unload_trailer_by_package_scan') if deps_incidents_attrs["manifest_id"].present? && manifest_lr.present?

         deps_incidents_attrs.store("incident_type", (manifest_lr.present? && check_user) ?  "Shortage" : "Excess" )
         package_labels = v
         update_manifest_lr_status_before_deps(package_labels, manifest, current_user) if deps_incidents_attrs["manifest_id"].present?

         lr_number = Lr.find_by_id(k.id).try(:number)
         deps_known_excess_images =  deps_images.select { |key, value| key.start_with? lr_number } if deps_images.present? && !manifest_lr.present?
         _deps = self.build_deps_incident!(deps_incidents_attrs, nil, package_labels, current_user, trip_scan_complete, deps_known_excess_images)
         if manifest_lr.present?
           shr_deps_inc = manifest.deps_incidents.where(lr_id: k.id, incident_type: DepsIncident::TYPE_SHORTAGE).last
           manifest_lr.update_attributes!(units_short: shr_deps_inc.deps_incident_details&.count) if shr_deps_inc.present?
         end
       end 
    end

    manifest.clear_manifest_temp_deps_pacakges
    return _deps
  end
  end


  def update_manifest_lr_status_before_deps(package_labels, manifest, current_user)
    package_labels.map do |pkg|
      lr = Lr.fetch_by_package_label(pkg, current_user.company_id, false)
      manifest_lr = manifest.manifest_lrs.detect{|mlr| mlr.lr_id == lr.id}
      manifest_lr.update_unloading_status_by_package!(manifest_lr.get_unload_facility_for(current_user.facility_id), current_user, true, true, true ) if manifest_lr.present? && !manifest_lr.unloaded?
    end
  end

  def build_deps_incident!(deps_incidents_attrs, units=nil, package_labels=nil, user, trip_scan_complete, deps_images)
    Facility.shipx_transaction do
        if (deps_incidents_attrs["lr_id"].present? && deps_incidents_attrs["incident_type"] == "Excess") || !units.present?
          _deps = self.deps_incidents.detect{|di| di.status == deps_incidents_attrs["status"] && di.manifest_id == deps_incidents_attrs["manifest_id"] && di.lr_id == deps_incidents_attrs["lr_id"] && di.incident_type == deps_incidents_attrs["incident_type"]}
        end

       _deps = self.deps_incidents.create!(deps_incidents_attrs) unless _deps.present?

      if units.present? 
        package_count = 0
        (1..units.to_i).to_a.each do |i|
            package_count += 1
            label = ("DEPS" + "%09d%03d" % [_deps.id, package_count])
            _deps_details = _deps.deps_incident_details.create!(package_label: label, is_new_label_generated: true)
        end
      else
        package_labels.each{|pac| _deps.deps_incident_details.create!(package_label: pac) unless _deps.deps_incident_details.map(&:package_label).include? pac}
      end

      if _deps.lr.present?
        _deps.lr.consignment_holds.new(hold_type: ConsignmentHold::HOLD_ON_DISCREPANCY).save! if !_deps.lr.hold_for_type(ConsignmentHold::HOLD_ON_DISCREPANCY).present?
        _deps.lr.create_deps_general_event(_deps, user)
      end

      if _deps.lr.present? && _deps.manifest.present? && _deps.incident_type == "Damaged"
         manifest_lr = _deps.manifest.manifest_lrs.detect{|mlr| mlr.lr_id == _deps.lr.id} 
         manifest_lr.update_attributes!(status: ManifestLr::STATUS_UNLOADED_WITH_ERROR) if manifest_lr.present? && manifest_lr.unloaded?
      end
      
      get_deps_images_from_temp(_deps) if _deps.manifest.present?

      if deps_images.present?
         deps_images.each{|k,v| _deps.attachments.build(:document => self.parse_image_data(v), :document_type => Attachment::DEPS_DOCUMENT_TYPE).save!}
      end
      
      _deps.manifest.close!(Time.current,nil,self.id) if trip_scan_complete == "true" && _deps.manifest.present? && _deps.manifest.manifest_lrs.map(&:reload).all?(&:unloaded?) && _deps.manifest.auto_close_on_unload?(self.id)
      _deps.manifest.update_attributes!(is_scan_complete: true) if trip_scan_complete == "true" && _deps.manifest.present?
    end
  end

  def get_deps_images_from_temp(_deps)
    return unless _deps.manifest.manifest_lr_deps_images.present?
    mldi = _deps.manifest.manifest_lr_deps_images.detect{|a| a.deps_type == _deps.incident_type && a.lr_id == _deps.lr_id}
    
    return unless mldi.present?
      mldi.attachments.each do |att|
          attachment = Attachment.find_by_id(att.id)
          attachment.attachable_id = _deps.id
          attachment.attachable_type = "DepsIncident"
          attachment.save!
      end
  end

  def facility_category_name
    facility_category.try(:name)
  end 

  def area_office_name
    area_office&.name
  end

  def regional_office_name
    regional_office&.name
  end

  def service_provider_name
    service_provider_facility&.company_name
  end

  protected

  def strip_spaces_for_code
    self.code = code.present? ? code.strip.presence : nil
  end

  def parse_image_data(base64_image)
    base64_image = base64_image.split(",")
    referer, filename, org_content_type, attr_name, = base64_image[0..3]
    base64_image = base64_image[4..-1].join(',')
    in_content_type, encoding, string = base64_image.split(/[:;,]/)[1..3]
    ref = referer.gsub!('update', 'record')
    @referer = ref.presence || referer
    @tempfile = Tempfile.new(filename)
    @tempfile.binmode
    @tempfile.write Base64.decode64(string)
    @tempfile.rewind
    # for security we want the actual content type, not just what was passed in
    # content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
    content_type = MIME::Types.type_for("#{filename}").first.content_type
    headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"

    # we will also add the extension ourselves based on the above
    # if it's not gif/jpeg/png, it will fail the validation in the upload model
    extension = content_type.match(/gif|jpeg|png/).to_s
    ActionDispatch::Http::UploadedFile.new({
      headers: headers,
      tempfile: @tempfile,
      content_type: content_type || org_content_type,
      filename: filename
    })
  end

  def display_pin?
    TranstechHelper.operational_parameter_for(nil, :display_pin_for_facility).present? # only supporting instance level
  end


=begin
  def add_primary_user_to_users_if_not_present_old
    if self.primary_user_id.present?
      unless self.facility_users.collect{|fu| fu.user_id}.include?(self.primary_user_id)
        fu = facility_users.build
        fu.user_id = self.primary_user_id
      end
    end
  end
=end

  def add_primary_user_to_users_if_not_present
    # a similar callback exist in users as well, therefore this is not required when facilities & users are created using a same form
    if self.primary_user_id.present? && self.facility_users.find_by_user_id(self.primary_user_id).blank?
        fu = facility_users.build(:user_id => self.primary_user_id)
    end
  end

  def check_for_inventory
    errors.add(:base, "#{name} has inventory, cannot be deleted") if has_inventory?
    errors.blank?
  end

  def move_users_to_primary_facility_of_company
    pfid = company.primary_facility&.id
    if self.id == pfid && !company_destroy then
      raise ShipxException.new("Users of primary facility may not be orphaned",self)
    end

    if company_destroy      
      owned_users.map{|u| u.company_destroy = true }
      owned_users.map(&:destroy)
    else
      owned_users.each do |u|
        u.facility_id = pfid
        u.save
      end
    end
    FacilityUser.where("facility_id = ?",id).delete_all
  end

  def create_or_update_coordinate_offline
    if attr_lat.present? && attr_lng.present?
      create_or_update_coordinate
    elsif coordinate.blank? || address_updated?
      if SidekiqWorker.is_worker_active?(CreateOrUpdateCoordinateWorker)
        Rails.logger.info("Facility---create_or_update_coordinate_offline---CreateOrUpdateCoordinateWorker---")
        CreateOrUpdateCoordinateWorker.perform_in(10.seconds, self.id, self.class.name)
      else
        Rails.logger.info("Facility---create_or_update_coordinate_offline---Delayjob---")
        # self.send_later :create_or_update_coordinate ### Comment code
        ### Update with Queue name coordinates
        self.send_later_with_options({queue: 'coordinates'}, :create_or_update_coordinate)
      end
    end
  end

  def set_lat_lng_updated_manually
    if coordinate.blank? && (attr_lat.present? || attr_lng.present?)
      self.lat_lng_updated_manually = true
    elsif coordinate.blank? 
      self.lat_lng_updated_manually = false
    elsif !lat_lng_updated_manually? && ((!attr_lat.nil? && attr_lat.to_f != coordinate.lng.to_f) || (!attr_lng.nil? && attr_lng.to_f != coordinate.lng.to_f))
      self.lat_lng_updated_manually = true
    end
    true
  end
  

  def create_or_update_coordinate
    Rails.logger.info("Inside start create_or_update_coordinate :#{coordinate&.inspect}, #{Time.now}")
    if coordinate.blank?
      self.create_coordinate(:address_line1 => address_line1, :address_line2 => address_line2,
                            :address_line3 => address_line3, :city => normalize_city_name,
                            :district       => district,
                            :state => normalize_state_name,  :pin => pin,
                            :attr_lat => attr_lat.presence, :attr_lng => attr_lng.presence)
    elsif address_updated? || (attr_lat.present? && attr_lng.present?)
      self.coordinate.update_attributes!(:address_line1 => address_line1, :address_line2 => address_line2,
                            :address_line3 => address_line3, :city => normalize_city_name,
                            :district       => district,
                            :state => normalize_state_name,  :pin => pin,
                            :attr_lat => attr_lat, :attr_lng => attr_lng)
    end
    Rails.logger.info("Inside end create_or_update_coordinate :#{coordinate&.inspect}, #{Time.now}")
  end



  def give_a_tmp_name_if_empty
    if name.blank?
      #if self.is_primary == true
        #self.name = 'Corporate Office'
      #else
        self.name = city + " office"
      #end
    end
  end

  def normalize_city_name
    if new_record? || city_changed?
      self.city = normalize_name(self.city)
    else
      self.city
    end
  end

  def normalize_state_name
    self.state = State.get_state_name(self.state)
  end

  def sanitize_phone_number
    self.phone_number = TranstechHelper.normalize_phone(phone_number, false, ph_country_code).presence || phone_number.presence
  end

  def sanitize_pin
    self.pin = pin.gsub(/\s+/, '') if pin.present?
  end

  def presence_of_address_attributes
    if is_address_book == true
      if is_ship_from_address.eql?(false) && is_ship_to_address.eql?(false)
        errors.add(:base, "Ship-from or ship-to must be specified")
      end
    end
  end

  def check_for_valid_gst_number
    code = State.find_by_name(state)&.code
    if gst_no_changed? && self.gst_no.present?
     errors.add(:base, "Invalid GST number")  unless TranstechHelper.valid_gst_number?(self.gst_no) && code == self.gst_no[0,2]
    end
  end

  def has_a_valid_facility_category
    if facility_category_id.present? && (facility_category.blank? || facility_category.category != Facility.to_s)
      errors.add(:base, "Not a valid facility category")
    end
  end

  def has_valid_pin?
    return unless pin.present?
    return unless new_record? || self.changes['pin'].present? || self.changes['state'].present?
    errors.add(:base, "Invalid Pin") unless TranstechHelper.valid_pin?(pin, state, override=true)
  end

  # NOTE Not a very secure method, searches across all the facilities. Therefore
  # the user of this method has the responsibility to filter results.
  # :company_id =>
  # :coordinate =>
  # :max_distance =>
  def self.neighbourhood_facilities(hash)
    company_ids = hash[:company_ids] || hash[:company_id]
    company_type = hash[:company_type] 
    coordinate = hash[:coordinate]
    max_distance = hash[:max_distance]
    max_distance = max_distance.nil? ? ShipX::Constants::MAX_ALLOWED_DISTANCE_TO_LOAD_STOP_FROM_NEAREST_FACILITY : max_distance

    coordinate.ensure_geocode if coordinate.present?

    condition = "1 = 1"
    if company_ids.present?
     condition = company_ids.is_a?(Array) ? "company_id in (?)" : "company_id = ?"
    end
    # condition = company_id.nil? ? "1 = 1" : "company_id = ?"
    if (company_type.present?) 
      condition.concat(" and exists ( select '1' from  companies where id = facilities.company_id and type = '#{company_type}' ) " )
    end

    condition.concat(" and exists ( select '1' from coordinates where coordinatable_id = facilities.id and coordinatable_type = ?" )
    if coordinate.present? && coordinate.lat.present?
      condition.concat(" and lat > ? and lat < ? and lng > ? and lng < ? " )
    end
    condition.concat(")")

    condition_params = []
    condition_params.push(condition)
    if company_ids.present?
      condition_params.push(company_ids)
    end

    condition_params.push(Facility.to_s)

    if coordinate.present? && coordinate.lat.present?
      gv = coordinate.geo_vector
      condition_params.push(gv.lat - gv.lat_delta(max_distance))
      condition_params.push(gv.lat + gv.lat_delta(max_distance))

      condition_params.push(gv.lng - gv.lng_delta(max_distance))
      condition_params.push(gv.lng + gv.lng_delta(max_distance))
    end

    Facility.where(*condition_params) #TODO: redo in rails 3 way
  end

  def inventory_param_change_allowed?
    if !new_record? && 
        ((track_inventory_changed? && !track_inventory_change.first.nil? && !track_inventory_change.last) || 
            (track_inventory_by_location_changed? && !track_inventory_by_location_change.first.nil? && !track_inventory_by_location_change.last)) && 
        has_inventory?
      errors.add(:base, "Facility has inventory, cannot disable inventory tracking")
    end
  end

  def valid_city_for_state
    if state.present? && city.present?
      if City.where(name: city, state: state).blank?
        city_alias = City.get_city_by_alias(city,state)
        if city == city_alias
          errors.add(:base, "Enter valid city for state")
        else
          self.city = city_alias
        end
      end
    end
  end

  def validate_payment_terms
    return nil unless payment_terms.present?
    parent_company_id = parent_company.is_a?(Company) ? parent_company.try(:id) : parent_company
    _shipx_customer = nil
    if company.present?
      _shipx_customer = company.shipx_customer
      company.shipx_customer_clear_cache if _shipx_customer.blank? # calling the shipx_customer method caches blank value
    end
    _company_id = _shipx_customer&.id.presence || parent_company_id
    _valid = CategoryCode.codes_for(CategoryCode::PAYMENT_TERMS, _company_id, true).include?(payment_terms)
    errors.add(:base, "Invalid Payment Term") unless _valid
  end


  def set_payment_terms
    return nil unless payment_terms.present?
    parent_company_id = parent_company.is_a?(Company) ? parent_company.try(:id) : parent_company
    _shipx_customer = nil
    if company.present?
      _shipx_customer = company.shipx_customer
      company.shipx_customer_clear_cache if _shipx_customer.blank? # calling the shipx_customer method caches blank value
    end
    _company_id = _shipx_customer&.id.presence || parent_company_id
    self.payment_terms = CategoryCode.code_objects_for_name(payment_terms, CategoryCode::PAYMENT_TERMS, _company_id).first&.name || self.payment_terms
  end

end

# == Schema Information
#
# Table name: facilities
#
#  id                                             :integer          not null, primary key
#  name                                           :string(255)
#  phone_number                                   :string(255)
#  company_id                                     :integer
#  created_at                                     :datetime
#  updated_at                                     :datetime
#  address_line1                                  :string(255)
#  address_line2                                  :string(255)
#  address_line3                                  :string(255)
#  city                                           :string(50)
#  state                                          :string(50)
#  pin                                            :string(8)
#  creator_id                                     :integer
#  updater_id                                     :integer
#  fax_number                                     :string(20)
#  is_primary                                     :boolean
#  is_address_book                                :boolean
#  is_ship_to_address                             :boolean          default(FALSE)
#  is_ship_from_address                           :boolean          default(FALSE)
#  primary_user_id                                :integer
#  is_booking_address                             :boolean          default(FALSE)
#  district                                       :string(30)
#  facility_category_id                           :integer
#  provides_weighing_service                      :boolean          default(FALSE)
#  tin                                            :string(25)
#  track_inventory                                :boolean
#  is_trans_shipment_facility                     :boolean          default(FALSE)
#  inventory_facility_id                          :integer
#  track_inventory_by_location                    :boolean
#  country_code                                   :string(2)
#  printer                                        :string(255)      default("none")
#  code                                           :string(64)
#  is_product_invoice_required_for_consignments   :boolean          default(FALSE)
#  is_consignment_value_required_for_consignments :boolean          default(FALSE)
#  is_ref1_required_for_consignments              :boolean          default(FALSE)
#  is_ref2_required_for_consignments              :boolean          default(FALSE)
#  geo_fence_radius                               :integer
#  gst_no                                         :string(255)
#  invoice_facility_id                            :integer
#  theme                                          :string(255)
#  managed_by_company_id                          :integer
#  system_generated_code                          :boolean          default(FALSE)
#  unloading_hours                                :float
#  facility_ref1                                  :string(255)
#  facility_ref2                                  :string(255)
#  facility_ref3                                  :string(255)
#  is_invoice_facility                            :boolean
#  parent_facility_id                             :integer
#  accounting_code                                :string(255)
#  lat_lng_updated_manually                       :boolean
#  created_through                                :string(255)
#  updated_through                                :string(255)
#  payment_terms                                  :string(255)
#  can_record_deps_incidents                      :boolean
#  manual_gate_check_in_mandatory                 :boolean          default(FALSE)
#  manual_gate_check_out_mandatory                :boolean          default(FALSE)
#  allow_vehicles_not_assigned_to_trip            :boolean          default(FALSE)
#  allow_users_to_reject_gate_check_in            :boolean          default(FALSE)
#  is_sez                                         :boolean          default(FALSE)
#  pickup_region_id                               :integer
#  delivery_region_id                             :integer
#  area_office_facility_id                        :integer
#  regional_office_facility_id                    :integer
#
# Indexes
#
#  index_facilities_on_city                   (city)
#  index_facilities_on_company_id_and_city    (company_id,city)
#  index_facilities_on_inventory_facility_id  (inventory_facility_id)
#
