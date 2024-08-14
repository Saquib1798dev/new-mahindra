class VendorBranchRelationship < ActiveRecord::Base
  # attr_accessible :facility_id, :vendor_id

  belongs_to      :subscribed_vendor,          :class_name => 'Company',  :foreign_key => :vendor_id
  belongs_to      :subscribed_branch,          :class_name => 'Facility', :foreign_key => :facility_id

  validates_uniqueness_of   :facility_id, scope: :vendor_id, :message => "^Vendor is already subscribed to this branch."
end

# == Schema Information
#
# Table name: vendor_branch_relationships
#
#  id          :integer          not null, primary key
#  vendor_id   :integer
#  facility_id :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
