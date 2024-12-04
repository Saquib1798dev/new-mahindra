class InventoryAudit < ActiveRecord::Base
  include FloatHelper
  # stampable

  belongs_to                :manufacturer,        :class_name => 'Company'
  belongs_to                :product
  belongs_to                :owner,               :class_name => 'Company'
  belongs_to                :facility
  belongs_to                :manifest
  belongs_to                :consignment,         :class_name => 'TransportOrder'

  delegate                  :unit_type, :to => :product

  before_validation         :set_qty_to_zero_if_nil

  validates_presence_of     :manufacturer_id, :product_id, :owner_id, :facility_id, :operation, :operation_date, :location
  validates_presence_of     :reason_code, :if => Proc.new{|temp| temp.operation == Inventory::INVENTORY_ADJUSTMENT}

  floatify                  :quantity_after, :quantity_before, :tran_quantity
  validates_numericality_of :quantity_after, :quantity_before, :tran_quantity

  validates_inclusion_of    :operation,            :in => Inventory::INVENTORY_OPERATIONS, :message => '^Invalid Operation'

  def self.find_inventory_audits(product_id, owner_id, facility_id, location, inventory_reference)
    inventory_reference = '' if inventory_reference.blank?
    where(:product_id => product_id, :owner_id => owner_id, :facility_id => facility_id, :location => location, :inventory_reference => inventory_reference).order('id desc').all
  end

  def reason_code_description
    @reason_code_desc ||= CategoryCode.find_by_id(reason_code).try(:name)||reason_code
  end

  def owner_show_name(c_id=nil) 
    (owner_id == c_id) ? 'self' : owner.try(:name)
  end

  def shipx_customer
    @shipx_customer ||= owner.try(:shipx_customer)
  end

  def inventory_reference=(value)
    value = '' if value.blank?
    write_attribute(:inventory_reference, value)
  end

  def consignment_display_number
    consignment.number + ("(#{consignment.invoice_number})" if consignment.invoice_number.present?).to_s
  end

  private
  def set_qty_to_zero_if_nil
    self.quantity_before = 0 if self.quantity_before.blank?
    self.quantity_after  = 0 if self.quantity_after.blank?
    self.tran_quantity   = 0 if self.tran_quantity.blank?
  end
end

# == Schema Information
#
# Table name: inventory_audits
#
#  id                   :integer          not null, primary key
#  manufacturer_id      :integer
#  product_id           :integer
#  owner_id             :integer
#  facility_id          :integer
#  operation            :string(15)
#  reason_code          :string(15)
#  manifest_id          :integer
#  consignment_id       :integer
#  additional_reference :string(50)
#  adjustment_notes     :string(255)
#  operation_date       :datetime
#  quantity_before      :decimal(12, 3)
#  quantity_after       :decimal(12, 3)
#  tran_quantity        :decimal(12, 3)
#  creator_id           :integer
#  updater_id           :integer
#  created_at           :datetime
#  updated_at           :datetime
#  location             :string(255)
#  inventory_reference  :string(255)      default(""), not null
#  fifo_no              :string(12)
#
