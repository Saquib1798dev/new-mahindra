class ManifestLrDepsImage < ActiveRecord::Base
  # attr_accessible :title, :body
  belongs_to :manifest
  belongs_to :lr
  
  has_many   :attachments, as: :attachable, dependent: :destroy, class_name: '::Attachment'
end

# == Schema Information
#
# Table name: manifest_lr_deps_images
#
#  id          :integer          not null, primary key
#  manifest_id :integer
#  lr_id       :integer
#  deps_type   :string(255)
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
