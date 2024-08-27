class InvoiceMinimumCharge < ActiveRecord::Base
  # stampable
  belongs_to                :customer,         :class_name => 'Company'
  belongs_to                :vendor,           :class_name => 'Company' 
  belongs_to                :vendor_facility,  :class_name => 'Facility'
  validates_presence_of     :customer_id, :vendor_id, :vendor_facility_id, :charge_type
  validates_numericality_of :fixed_charge,   :if => Proc.new { |x| x.fixed_charge.present? }, :greater_than_or_equal_to => 0
  validates_numericality_of :minimum_charge, :if => Proc.new { |x| x.minimum_charge.present? }, :greater_than_or_equal_to => 0
  validate                  :fixed_or_minimum_charge_should_be_present
  delegate                  :name, :to => :vendor_facility, :prefix => true, :allow_nil => true

  private
  def fixed_or_minimum_charge_should_be_present
    errors.add(:base, "Fixed charge or Minimum charge should be specified") if fixed_charge.to_f < 0.0 && minimum_charge.to_f < 0.0
  end
end

# == Schema Information
#
# Table name: invoice_minimum_charges
#
#  id                 :integer          not null, primary key
#  vendor_id          :integer
#  customer_id        :integer
#  vendor_facility_id :integer
#  charge_type        :string(30)       not null
#  fixed_charge       :decimal(12, 3)
#  minimum_charge     :decimal(12, 3)
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime
#  updated_at         :datetime
#
