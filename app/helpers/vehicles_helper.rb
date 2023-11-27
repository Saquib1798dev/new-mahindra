# == Schema Information
#
# Table name: vehicles
#
#  id                         :integer          not null, primary key
#  registration_number        :string(20)
#  owners_name                :string(100)
#  permit_number              :string(50)
#  chasis_number              :string(50)
#  insurance_number           :string(50)
#  insurancecopy_file_name    :string(255)
#  insurancecopy_content_type :string(255)
#  insurancecopy_file_size    :integer
#  rcbookcopy_file_name       :string(255)
#  rcbookcopy_content_type    :string(255)
#  rcbookcopy_file_size       :integer
#  vehicle_category           :string(255)
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  insurance_with             :string(60)
#  engine_number              :string(25)
#  truck_category_id          :integer
#  manufacturer_name          :string(255)
#  manufactured_on            :string(255)
#  manufacturer_model         :string(255)
#  np_available               :boolean
#  permit_expiring_at         :datetime
#  fc_status                  :string(255)
#  is_blacklisted             :boolean
#  blacklist_reason_code      :string(255)
#  notes                      :text
#  gps_device_id              :integer
#
# Indexes
#
#  index_vehicles_on_id                   (id)
#  index_vehicles_on_registration_number  (registration_number)
#

module VehiclesHelper
	include CheckListHeadersHelper
end
