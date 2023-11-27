# == Schema Information
#
# Table name: drivers
#
#  id                       :integer          not null, primary key
#  name                     :string(100)
#  mobile_number            :string(20)
#  license                  :string(255)
#  licensecopy_file_name    :string(255)
#  licensecopy_content_type :string(255)
#  licensecopy_file_size    :integer
#  created_at               :datetime
#  updated_at               :datetime
#  company_id               :integer
#  pan_number               :string(255)
#  aadhar_number            :string(255)
#  bank_name                :string(255)
#  account_number           :string(255)
#  bank_branch              :string(255)
#  licence_expiring_at      :date
#
# Indexes
#
#  index_drivers_on_id    (id)
#  index_drivers_on_name  (name)
#

module DriversHelper
end
