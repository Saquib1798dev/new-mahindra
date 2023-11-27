class InternalConsignmentPod < ActiveRecord::Base
  # attr_accessible :title, :body
  belongs_to :pod
  belongs_to :lr
end

# == Schema Information
#
# Table name: internal_consignment_pods
#
#  id         :integer          not null, primary key
#  lr_id      :integer
#  status     :string(255)
#  pod_id     :integer
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
