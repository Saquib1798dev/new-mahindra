require 'test_helper'

class AttachmentTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: attachments
#
#  id                    :integer(4)      not null, primary key
#  document_file_name    :string(255)
#  document_content_type :string(255)
#  document_file_size    :integer(4)
#  document_updated_at   :datetime
#  document_type         :string(255)
#  attachable_id         :integer(4)
#  attachable_type       :string(255)
#  creator_id            :integer(4)
#  updater_id            :integer(4)
#  created_at            :datetime
#  updated_at            :datetime
#

