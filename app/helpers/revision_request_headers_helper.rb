# == Schema Information
#
# Table name: revision_request_headers
#
#  id               :integer          not null, primary key
#  entityable_id    :integer
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  entityable_type  :string(25)
#  revision_type_id :integer
#  active           :boolean          default(TRUE)
#  approver_notes   :string(255)
#  requester_notes  :string(255)
#

module RevisionRequestHeadersHelper
end
