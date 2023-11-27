class FuelLocationDetail < ActiveRecord::Base
  # attr_accessible :title, :body
  belongs_to :fuel_location, class_name: "FuelLocation"
  belongs_to :category_code, foreign_key: "location_id"
end

# == Schema Information
#
# Table name: fuel_location_details
#
#  id               :integer          not null, primary key
#  fuel_location_id :integer
#  location_name    :string(255)
#  location_id      :integer
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
