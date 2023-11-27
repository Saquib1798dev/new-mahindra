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

module AllowableExcursionsHelper
end
