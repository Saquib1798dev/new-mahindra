class AllowableExcursion < ActiveRecord::Base
  belongs_to  :shipper
  validates_presence_of     :code, :shipper_id
  validates_uniqueness_of   :code, scope: [:shipper_id], allow_blank: false, message: '^Allowabale excursion code must be unique'
  validates :min_temperature, numericality: true
  validates :max_temperature, numericality: true

  def display_name
    description.present? ?
        "#{code} - #{description} #{temperature_range}" :
        "#{code} #{temperature_range}"
  end

  def temperature_range
    "(#{min_temperature}\u2103 to #{max_temperature}\u2103)"
  end
end

# == Schema Information
#
# Table name: allowable_excursions
#
#  id              :integer          not null, primary key
#  shipper_id      :integer
#  code            :string(64)
#  description     :string(256)
#  min_temperature :float
#  max_temperature :float
#  creator_id      :integer
#  updater_id      :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
