class SupplementaryServiceOrderLine < ActiveRecord::Base
  belongs_to  :supplementary_service_order
  belongs_to  :service_item
  validates_presence_of     :service_item_id, message: '^At least one service item must be present'

  def self.supplementary_service_unit_types(company=nil)
   CategoryCode.code_objects_for("SupplementaryServiceUnitType",company).map(&:name).compact
  end

  def units_for_charge
    _units = units_completed if supplementary_service_order.status == SupplementaryServiceOrder::STATUS_COMPLETED
    _units = 0 if supplementary_service_order.status == SupplementaryServiceOrder::STATUS_CANCELED
    _units.presence || units
  end
  
end

# == Schema Information
#
# Table name: supplementary_service_order_lines
#
#  id                             :integer          not null, primary key
#  service_item_id                :integer
#  supplementary_service_order_id :integer
#  units                          :decimal(12, 3)
#  units_completed                :decimal(12, 3)
#  unit_type                      :string(20)
#  creator_id                     :integer
#  updater_id                     :integer
#  created_at                     :datetime
#  updated_at                     :datetime
#
# Indexes
#
#  supplementary_so_lines_so_id  (supplementary_service_order_id)
#
