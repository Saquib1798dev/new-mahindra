class Zone < ActiveRecord::Base
  # stampable
  belongs_to  :facility
  validates_presence_of     :facility_id, :zone
  validates_uniqueness_of   :zone, scope: [:facility_id], message: '^Zone names should be uniq'

  def self.list_for(facility)
    return [] if facility.blank?
    where(facility_id: facility).map { |z| [z.name, z.name] }
  end

end

# == Schema Information
#
# Table name: zones
#
#  id          :integer          not null, primary key
#  facility_id :integer
#  zone        :string(64)
#  creator_id  :integer
#  updater_id  :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
