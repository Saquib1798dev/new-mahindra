class FacilityChecklist < ActiveRecord::Base
  # attr_accessible :title, :body
  belongs_to :facility
  belongs_to :check_list_header
  validates_uniqueness_of :check_list_header_id, scope: [:cl_type,:facility_id],:message => '^Already this checklist has been associated with this type'
end

# == Schema Information
#
# Table name: facility_checklists
#
#  id                   :integer          not null, primary key
#  check_list_header_id :integer
#  facility_id          :integer
#  cl_type              :string(255)
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#
