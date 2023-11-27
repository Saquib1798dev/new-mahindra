class InternalOrder < ActiveRecord::Base
	OPEN = 'open'
	CLOSED = 'closed'

	belongs_to   :provided_service
  belongs_to   :service_category
  belongs_to   :customer,   				:class_name => 'Company',  :foreign_key => :customer_id
  belongs_to   :vendor,     				:class_name => 'Company',  :foreign_key => :vendor_id
  belongs_to   :invoice_facility,   :class_name => 'Facility', :foreign_key => :invoice_facility_id 
  has_many     :events,             :as => :eventable,         :dependent => :destroy
  has_many     :contracts
  has_many     :holds, as: :entityable, dependent: :destroy
  after_save   :suspend_contracts, :if => Proc.new { |cm| cm.status == CLOSED }
  validates_uniqueness_of           :number#, scope: :customer_id
  validates_presence_of             :number, :customer_id, :vendor_id, :start_date, :end_date
  validate                          :end_date_is_after_start_date
  before_update                     :create_attributes_modified_event
  after_create                      :internal_order_create_event
  attr_accessor                     :holds_list

  def customer_name
    customer.try(:name)
  end

  def service_category_name
    service_category.try(:name)
  end

  def internal_order_create_event
    generate_internal_order_event!({event_type: Event::CREATED, description:"#{self.class.name} #{self.number} #{Event::CREATED}"})
  end

  def create_attributes_modified_event
    return if updater_id.blank?
    changed_attrs_array = self.changes.select{|k,v| v.compact.uniq.detect(&:present?)}.keys
    mention_attrs = changed_attrs_array.select{ |ch| !['updated_at', "updater_id"].include?(ch) }
    return if mention_attrs.blank?
    description = mention_attrs.map{|str| str.try(:titleize) }.join(", ") + " is modified"
    generate_internal_order_event!({description: description})
  end

  def generate_internal_order_event!(attrs={})
    self.events.build(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence || nil,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :reported_by => attrs[:reported_by].presence || nil, 
                      :creator_id => attrs[:creator].presence || updater,
                      :occurred_at => attrs[:occurred_at].presence || Time.current).save!
  end

  def is_commercial_hold?
    self.holds.detect{|h|  h.hold_type.hold_type.downcase == 'commercial hold' }.present?
  end

  private

  def suspend_contracts
  	Contract.transaction do
  		contracts.where(status: Contract::CREATED).each do |contract|
  			contract.update_attributes(status: Contract::SUSPENDED, suspended_at: Time.now)
  			contract.create_general_event({description: "Auto Suspended from #{Time.now}"}, updater)
  		end
  	end
  end

  def end_date_is_after_start_date
    return if end_date.blank? || start_date.blank?
    errors.add(:end_date, "cannot be before the start date") if end_date < start_date
  end
end

# == Schema Information
#
# Table name: internal_orders
#
#  id                                     :integer          not null, primary key
#  number                                 :string(50)
#  description                            :string(255)
#  status                                 :string(25)
#  customer_id                            :integer
#  vendor_id                              :integer
#  start_date                             :date
#  end_date                               :date
#  provided_service_id                    :integer
#  profit_center                          :string(255)
#  cost_center                            :string(255)
#  business_area                          :string(255)
#  invoice_facility_id                    :integer
#  invoice_facility_name                  :string(255)
#  invoice_facility_state                 :string(255)
#  plant                                  :string(255)
#  branch_name                            :string(255)
#  location_name                          :string(255)
#  controlling_area                       :string(255)
#  delivery_address                       :string(255)
#  company_code                           :string(25)
#  project_manager_name                   :string(255)
#  order_type                             :string(255)
#  order_category                         :string(255)
#  statistical                            :string(255)
#  primary_vertical                       :string(255)
#  secondary_vertical                     :string(255)
#  network_vertical                       :string(255)
#  industry                               :string(255)
#  opportunity                            :string(255)
#  group                                  :string(255)
#  group_extension                        :string(255)
#  cluster                                :string(255)
#  tax_classification_for_output_services :string(255)
#  creator_id                             :integer
#  updater_id                             :integer
#  created_at                             :datetime         not null
#  updated_at                             :datetime         not null
#  service_category_id                    :integer
#  sub_activity                           :string(255)
#
# Indexes
#
#  index_internal_orders_on_number_and_customer_id  (number,customer_id)
#
