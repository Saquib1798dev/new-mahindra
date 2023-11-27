class AttachmentInprogress < ActiveRecord::Base
  has_many      :attachments,  :as => :attachable, :dependent => :destroy, :class_name => '::Attachment'
end

# == Schema Information
#
# Table name: attachment_inprogresses
#
#  id         :integer          not null, primary key
#  barcode    :string(255)
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
