require File.dirname(__FILE__) + '/../test_helper'

class MessageDetailTest < ActiveSupport::TestCase
  pending_test "should be able to create a message attached to a quote" do
    message = MessageDetail.new(:subject => 'test subject',
                                :body => 'test body',
                                :sender => User.find_by_login('fclerk1'),
                                :recipient => Facility.first)
    Quote.first.message_details << message
    message.save!
    assert message.errors.empty?
  end

  test "creating a message without an attached object is not allowed" do
    message = MessageDetail.new(:subject => 'test subject',
                                :body => 'test body',
                                :sender => User.find_by_login('fclerk1'),
                                :recipient => Facility.first)
    message.save
    assert !message.errors.empty?
  end
end

# == Schema Information
#
# Table name: message_details
#
#  id               :integer(4)      not null, primary key
#  subject          :string(255)
#  body             :text
#  creation_type    :string(10)      default("USER")
#  messageable_type :string(255)
#  messageable_id   :integer(4)
#  created_at       :datetime
#  updated_at       :datetime
#  creator_id       :integer(4)
#  updater_id       :integer(4)
#  sent_message_id  :integer(4)
#  message_type     :string(30)
#  is_task          :boolean(1)
#  state            :string(15)
#  state_updater_id :integer(4)
#  state_updated_at :datetime
#

