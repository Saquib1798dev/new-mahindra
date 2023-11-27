require 'test_helper'

class NotificationMailerTest < ActionMailer::TestCase
  test "welcome_shipper" do
    @expected.subject = 'NotificationMailer#welcome_shipper'
    @expected.body    = read_fixture('welcome_shipper')
    @expected.date    = Time.now

    #assert_equal @expected.encoded, NotificationMailer.create_welcome_shipper(Shipper.first.primary_user).encoded
  end

  test "shipper_activated" do
    @expected.subject = 'NotificationMailer#shipper_activated'
    @expected.body    = read_fixture('shipper_activated')
    @expected.date    = Time.now

    #assert_equal @expected.encoded, NotificationMailer.create_shipper_activated(Shipper.first.primary_user).encoded
  end

end
