class Gate < ActiveRecord::Base
  belongs_to  :facility
  has_many    :vehicle_availabilities,                       :class_name => 'VehicleAvailability', :foreign_key => 'gate_id', dependent: :destroy
  validates_presence_of         :name

  def gate_in_use?
    VehicleAvailability.where(gate_id: id, :status => VehicleAvailability::ACTIVE_GATE_IN_STATUS).present?
  end
end

# == Schema Information
#
# Table name: gates
#
#  id                :integer          not null, primary key
#  name              :string(255)
#  facility_id       :integer
#  check_in_allowed  :boolean
#  check_out_allowed :boolean
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
