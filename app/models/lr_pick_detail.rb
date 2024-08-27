class LrPickDetail < ActiveRecord::Base
  include FloatHelper
  # stampable

  belongs_to                  :lr_content
  delegate                    :product_id, :product_name, :source_inventory_facility, :unit_type, :to => :lr_content

  validates_presence_of       :lr_content, :message => "^Record does not belong to a valid consignment line"
  validates_presence_of       :location
  validates_presence_of       :product_id, :if => Proc.new { |x| x.lr_content.present? }, :message => "^Inventory not tracked for product"
  validate                    :valid_location?, :if => Proc.new { |x| x.lr_content.present? && x.location.present? }
  validate                    :valid_inventory_reference?, :if => Proc.new { |x| x.lr_content.present? }

  floatify                    :units
  validates_numericality_of   :units,      :greater_than => 0
  validate                    :float_allowed_for_units?, :if => Proc.new { |x| x.units > 0 }
  validate                    :units_picked_cannot_exceed_lr_line, :if => Proc.new { |x| x.lr_content.present? && x.units > 0 }

  attr_accessor               :inventory_id

  def inventory_reference=(val)
    val = "" if val.nil?
    write_attribute(:inventory_reference, val)
  end

  def shipx_customer
    @shipx_customer ||= self.lr_content.try(:shipx_customer)
  end

  def inventory_id=(val)
    @inventory_id = val
    inv = source_inventory_facility.inventories.find_by_id(val) #TODO: security risk?
    if inv && inv.product_id == product_id && inv.owner_id == lr_content.source_inventory_owner.id
      self.location = inv.location
      self.inventory_reference = inv.inventory_reference
      self.fifo_no = inv.fifo_no
      self.units = [lr_content.units, inv.quantity].min
    else
      self.location = nil
      self.fifo_no = ""
      self.inventory_reference = ""
      self.units = 0
    end
  end

  private
  def valid_location?
    errors.add(:location, "^Invalid location") unless source_inventory_facility.present? && source_inventory_facility.valid_location?(location)
  end

  def units_picked_cannot_exceed_lr_line
    errors.add(:units, "cannot be more than consignment line") if lr_content.units < units
    #TODO: validate sum(units) across multiple pick lines
  end

  def valid_inventory_reference?
    if lr_content.inventory_reference.present? && inventory_reference != lr_content.inventory_reference 
      errros.add(:inventory_reference, "^Inventory reference does not match with consignment line")
    end
  end

end

# == Schema Information
#
# Table name: lr_pick_details
#
#  id                  :integer          not null, primary key
#  lr_content_id       :integer          not null
#  location            :string(255)
#  inventory_reference :string(255)      default(""), not null
#  units               :decimal(12, 3)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  fifo_no             :string(12)
#
# Indexes
#
#  unique_lr_pick_detail_index  (lr_content_id,location,inventory_reference) UNIQUE
#
