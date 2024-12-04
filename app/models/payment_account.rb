class PaymentAccount < ActiveRecord::Base
  include Xmlable

  belongs_to      :payment_account_entity, :polymorphic=> true
  ENTITY_TYPE_COMPANY = 'company'
  ENTITY_TYPE_VENDOR = 'vendor'
  ENTITY_TYPE_DRIVER = 'driver'
  ENTITY_TYPE_CUSTOMER = 'customer'
  PAYMENT_ACCOUNT_TYPES = CategoryCode.codes_for('PaymentAccountType')
  validates     :payment_account_type, :inclusion => {:in => PAYMENT_ACCOUNT_TYPES }
  validates     :account_number, :presence => true
  validate      :phone_number_format
  validate      :validate_account_identifier
  validate      :validate_account_name
  has_many          :events,                     :as => :eventable,   :dependent => :destroy
  has_many          :message_details,            :as => :messageable
  before_validation :sanitize_phone_no
  after_update      :record_update_event
  validates_uniqueness_of :account_number, :scope => [:payment_account_entity_type,:payment_account_entity_id], :message => " is already present"
  attr_accessor :country_code
  def phone_number_format   
    unless phone_no.blank?
      prefix = '+' if country_code.blank?
      errors.add(:base, "Please enter the valid phone number") unless TranstechHelper.valid_for_country?([prefix, phone_no].join, country_code) 
    end
  end

  def sanitize_phone_no
    self.phone_no = TranstechHelper.normalize_phone(phone_no, false, country_code).presence || phone_no.presence
  end

  def masked_account_number
    # Mimimum 3 digit masked if 4 or more digits. 
    return unless account_number.present?
    if account_number.size > 7
      masked_account_number = account_number[0..1] + "-XXXX"*((account_number.size-5)/4) + "-" + "X"*((account_number.size-5)%4) +  "-"  + account_number[-3..-1]
    elsif account_number.size > 5
      masked_account_number = account_number[0] + "-" + "X"*(account_number.size-3) + "-" + account_number[-2..-1]
    else 
      masked_account_number = "X"*(account_number.size-1) + "-" + account_number[-1]
    end
    masked_account_number
  end

  def display_payment_account
    "#{account_name} - #{account_provider_name} - #{masked_account_number}"
  end

  def shipx_customer_id
    shipx_customer&.id.presence ||
      (payment_account_entity.respond_to?(:shipx_customer_id) && payment_account_entity.shipx_customer_id).presence
  end

  def validate_account_identifier
    errors.add(:base, "Account provider code is invalid") unless has_valid_account_provider_identifier?
  end
  
  def has_valid_account_provider_identifier?
    CategoryCode.code_objects_for_name(account_provider_identifier, "Account Provider Code", self.shipx_customer_id).present?
  end

  def validate_account_name
    errors.add(:base, "Account Provider name is invalid") unless has_valid_account_provider_name?
  end

  def has_valid_account_provider_name?
    CategoryCode.code_objects_for_name(account_provider_name, "Account Provider Name", self.shipx_customer_id).present?
  end

  def record_update_event(user = nil)
    return unless changes.present?
    generate_payment_account_event({event_type: Event::PAYMENT_ACCOUNT_MODIFIED, description: "#{updated_fields.titleize} fields are updated." }) if !id_changed? && changed.present? && updated_fields.present?
  end

  def generate_payment_account_event(attrs={}, user = nil)
    self.events.build(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("PaymentAccount", attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :reported_by => attrs[:reported_by].presence || nil,
                      :event_location_facility_id =>  user&.facility_id&.presence || updater&.facility_id.presence,
                      :event_location => user&.facility&.city_name&.presence,
                      :creator_id => user&.id.presence || self.updater_id,
                      :updater_id => user&.id.presence || self.updater_id,
                      :occurred_at => attrs[:occurred_at].presence || Time.current).save!
  end

  def updated_fields
    return nil if changed.blank?
    filter_fields = ["created_at", "updated_at", "creator_id", "updater_id"]
    fields = changed - filter_fields
    return nil if fields.blank?
    fields = fields.collect(&:capitalize).join(",")
    fields.length > fields[0..225].length ? fields[0..225] << ".." : fields
  end

  def service_provider_facilities(event=nil)
    _service_providers = [creator_company,account_owner_company].compact
    [[creator.try(:primary_facility)], [], _service_providers.uniq.map(&:primary_facility), [event.try(:event_location_facility_for, _service_providers.map(&:id))]]
  end

  def customer_facilities(event=nil)
    _customers = [creator_company, account_owner_company].compact
    [[creator.try(:primary_facility)], [], _customers.uniq.map(&:primary_facility), [event.try(:event_location_facility_for, _customers.map(&:id))]]
  end

   def creator_company
    @creator_company ||= creator.try(:company)
  end

  def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:account_name, :account_number, :account_provider_name, :account_provider_identifier, :account_provider_description, :payment_account_type]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:account_name, :account_number, :account_provider_name, :account_provider_identifier, :account_provider_description, :payment_account_type]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def sms_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:account_name, :account_number, :account_provider_name, :account_provider_identifier, :account_provider_description, :payment_account_type]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_customer
    @shipx_customer ||= (account_owner_company.try(:shipx_customer?) && account_owner_company).presence ||
                         (creator_company.try(:shipx_customer?) && creator_company).presence ||
                         account_owner_company.try(:shipx_customer).presence ||
                         creator_company.try(:shipx_customer).presence ||
                         account_owner_company.presence || creator_company.presence
    @shipx_customer
  end

  def all_events(from_time=nil, to_time=nil,event_count=nil)
    evnts = events.sort_by(&:occurred_at)
    evnts = events.select { |e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time) } if from_time.present? || to_time.present?
    evnts = evnts.last(event_count) if event_count.present? && evnts.count >= event_count
    evnts
  end

  private

  def account_owner_company
    return creator_company if payment_account_entity_type == "Driver"
    return payment_account_entity&.company if payment_account_entity_type == "Facility"
    return payment_account_entity if payment_account_entity_type == "Company"
    return creator_company
 end

end

# == Schema Information
#
# Table name: payment_accounts
#
#  id                           :integer          not null, primary key
#  account_name                 :string(50)
#  account_number               :string(50)
#  account_provider_name        :string(50)
#  account_provider_identifier  :string(50)
#  account_provider_description :string(100)
#  payment_account_type         :string(20)
#  phone_no                     :string(20)
#  payment_account_entity_id    :integer          not null
#  payment_account_entity_type  :string(255)      not null
#  active                       :boolean
#  creator_id                   :integer
#  updater_id                   :integer
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  can_pay_from                 :boolean
#  can_receive_into             :boolean
#
# Indexes
#
#  idx_payment_accounts_on_entity  (payment_account_entity_type,payment_account_entity_id)
#
