class FreightChargeRevision < ActiveRecord::Base
  # stampable
  audited                   :associated_with => :contract, allow_mass_assignment: true, except: [:contract_id, :charge_sign, :creator_id, :updater_id]
  belongs_to :contract
  validates_presence_of     :effective_date
  validates_inclusion_of    :uom,           in: [ABSOLUTE, PERCENTAGE]
  validates_inclusion_of    :charge_sign,   in: ['+', '-']
  validates_numericality_of :charge,        greater_than_or_equal_to: 0
  accepts_nested_attributes_for             :contract

  def display_sign_charge
    "#{charge_sign} #{display_charge}"
  end

  def display_charge
    charge.to_f
  end

  def charge_for(total_charge, units=nil)
    _units = units.to_f
    _units = 1 if _units <= 0
    total_charge = total_charge.to_f
    delta = (uom == PERCENTAGE) ? total_charge * (charge.to_f / 100.0) : charge.to_f * + _units
    total_charge.public_send(charge_sign, delta)
  end
end

# == Schema Information
#
# Table name: freight_charge_revisions
#
#  id             :integer          not null, primary key
#  contract_id    :integer
#  name           :string(255)
#  effective_date :datetime
#  uom            :string(255)      default("Absolute")
#  charge_sign    :string(255)      default("+")
#  charge         :decimal(12, 3)
#  notes          :text
#  creator_id     :integer
#  updater_id     :integer
#  created_at     :datetime
#  updated_at     :datetime
#
