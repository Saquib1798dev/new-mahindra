class TagRelationship < ActiveRecord::Base
  belongs_to :tag
  belongs_to :taggable, polymorphic: true

end

# == Schema Information
#
# Table name: tag_relationships
#
#  id            :integer          not null, primary key
#  taggable_id   :integer
#  taggable_type :string(50)
#  tag_id        :integer
#  creator_id    :integer
#  updater_id    :integer
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  purpose       :string(255)
#
