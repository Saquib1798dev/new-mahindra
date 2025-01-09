class Inventory < ActiveRecord::Base
  include Comparable
  include FloatHelper

  # stampable

  SHIPPING             = 'shipping'
  RECEIVING            = 'receiving'
  INVENTORY_ADJUSTMENT = 'adjustment'
  INVENTORY_MOVE       = 'move'
  INVENTORY_PICK       = 'picking'
  INVENTORY_UNPICK     = 'unpick'
  INVENTORY_OPERATIONS = [SHIPPING, RECEIVING, INVENTORY_ADJUSTMENT, INVENTORY_MOVE, INVENTORY_PICK, INVENTORY_UNPICK]
  FIFO_NULL_SORT_VALUE = "ZZZZZZZZZZZZ"
  RELATED_ENTITIES     = [:manufacturer, :facility, :owner, :product]


  has_many                  :message_details,     :as => :messageable
  belongs_to                :manufacturer,        :class_name => 'Company'
  belongs_to                :product
  belongs_to                :owner,               :class_name => 'Company'
  belongs_to                :facility

  delegate                  :unit_type, :to => :product, :allow_nil => true

  validates_presence_of     :manufacturer_id, :product_id, :owner_id, :facility_id, :location
  validate                  :valid_location?, :if => Proc.new { |x| x.location }

  floatify                  :quantity
  validates_numericality_of :quantity
  validate                  :float_allowed_for_quantity?, :if => Proc.new { |x| x.product_id.present? }

  before_save               :reset_fifo_if_required, :if => Proc.new { |x| x.changed.include?("fifo_no") }

  # acts_as_xapian :texts =>  RELATED_ENTITIES.map { |entity| "#{entity}_name".to_sym } + [:location, :inventory_reference] ,
  #                :terms =>  [[:manufacturer_id_to_s, "A", "company"],
  #                            [:facility_id_to_s,     "F", "facility"],
  #                            [:owner_id_to_s,        "O", "owner"],
  #                            [:product_id_to_s,      "P", "product"]]


  def self.find_inventory(product_id, owner_id, facility_id, location, inventory_reference)
    inventory_reference = '' if inventory_reference.blank?
    find_by_product_id_and_owner_id_and_facility_id_and_location_and_inventory_reference(product_id, owner_id, facility_id, location, inventory_reference)
  end

  def self.node_inventory(facility_id, product_id, owner_id, only_available=false)
    #find_all_by_product_id_and_owner_id_and_facility_id(product_id, owner_id, facility_id)
    conditions = ["product_id = ? and owner_id = ? and facility_id = ?"]
    conditions << product_id << owner_id << facility_id
    only_available ? conditions[0] << " and quantity > ?" : conditions[0] << " and quantity <> ?" # ignore zero qty records
    conditions << 0

    self.where(*conditions).all
  end

  def self.fifo_no_for(timestamp)
    timestamp.strftime("%Y-%m-%d")
  end

  def self.operations_list
    @operations_list ||= INVENTORY_OPERATIONS.map{|x| [x.titleize, x]}.unshift(['Select Operation', nil])
  end

  RELATED_ENTITIES.each do |entity|
    define_method("#{entity}_id_to_s") { send("#{entity}_id").to_s }
  end

  (RELATED_ENTITIES-[:facility, :product]).each do |entity|
    define_method("#{entity}_name") { send(entity).try(:name) }
  end

  def facility_name
    @facility_name ||= facility.try(:print_name)
  end

  def product_name
    @product_name ||= product.try(:display_name)
  end

  def product_unit_type
    @product_unit_type ||= product.try(:unit_type)
  end

  def shipx_customer
    @shipx_customer ||= owner.try(:shipx_customer)
  end

  def audits
    InventoryAudit.find_inventory_audits(product_id, owner_id, facility_id, location, inventory_reference)
  end

  def visible_to(user)
    user.facility_ids.include?(facility_id) || user.subscribed_facility_ids.include?(facility_id) ||
        ([owner_id, manufacturer_id].include?(user.employed_by_id) && !user.employed_by.facility_ids.include?(facility_id))
  end

  def owner_show_name(c_id=nil) 
    (owner_id == c_id) ? 'self' : owner.try(:name)
  end

  def inventory_reference=(value)
    value = '' if value.blank?
    write_attribute(:inventory_reference, value)
  end

  def quantity=(value)
    value = 0 if value.nil?
    write_attribute(:quantity, value)
  end

  def <=>(other)
    id.to_i <=> other.id.to_i # TODO: implement better logic
  end

  def availability_sorter
    str = fifo_no.present? ? fifo_no : FIFO_NULL_SORT_VALUE
    str += "%012.3f" % quantity
    str
  end

  def availability_display_string
    _string = ""
    _string << "#{inventory_reference}" if inventory_reference.present?
    _string << "; " + "#{fifo_no}" if fifo_no.present?
    _string = " (#{_string})" if _string.present?

    "#{location} -- #{quantity}" << _string.to_s
  end

  def available_for_pick?(reference, min_qty=0)
    quantity > 0 && quantity >= min_qty && 
      (reference.blank? || reference == inventory_reference) && 
      facility.pick_from_location?(location)
  end

  def message_reference
    "#{product_name} (#{facility_name})"
  end

  def message_recipient_list(current_company_id=nil)
    other_company_ids = [owner_id, manufacturer_id].compact.uniq
    Facility.where("company_id = ? OR (company_id in (?) and is_primary = ?)", facility.company_id, other_company_ids, true).all +
      Facility.where(:company_id => other_company_ids, :inventory_facility_id => facility.id).all 
  end

  def default_message_body
    "Inventory Details: #{product_name} / #{inventory_reference} / #{fifo_no} / #{quantity} #{product_unit_type} (#{facility_name})\n\n"
  end

  def non_zero?
    quantity != 0.0
  end

  private

  def reset_fifo_if_required
    #skip updating fifo_no unless it is a new record or original quantity at that location was 0
    unless(new_record? || (changed.include?("quantity") && changes["quantity"].first.to_f == 0.0))
      self.fifo_no = changes["fifo_no"].first
    end 
  end

  def valid_location?
    errors.add(:location, "^Invalid location") unless facility.try(:valid_location?, location)
  end
end

# == Schema Information
#
# Table name: inventories
#
#  id                  :integer          not null, primary key
#  manufacturer_id     :integer
#  product_id          :integer
#  owner_id            :integer
#  facility_id         :integer
#  quantity            :decimal(12, 3)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  lock_version        :integer          default(0)
#  location            :string(255)
#  inventory_reference :string(255)      default(""), not null
#  fifo_no             :string(12)
#
# Indexes
#
#  unique_inventory_index  (product_id,owner_id,facility_id,location,inventory_reference) UNIQUE
#
