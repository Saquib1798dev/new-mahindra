require File.dirname(__FILE__) + '/../test_helper'

class ServiceProviderTest < ActiveSupport::TestCase
  def setup
    @s = companies(:venky)
  end

  pending_test "write more tests for service_provider" do
  end

  test "uniquness of name" do
    assert_no_difference 'ServiceProvider.count' do
      s = ServiceProvider.new(@s.attributes)
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:name)
    end
  end

  test "the state transitions" do
    assert !@s.created?
    assert @s.active?

    assert @s.suspend
    assert !@s.active?
    assert @s.suspended?

    assert @s.activate
    assert @s.active?
    assert !@s.suspended?

    assert @s.decline
    assert !@s.active?
  end
end


# == Schema Information
#
# Table name: companies
#
#  id                             :integer(4)      not null, primary key
#  name                           :string(60)
#  created_at                     :datetime
#  updated_at                     :datetime
#  creator_id                     :integer(4)
#  updater_id                     :integer(4)
#  type                           :string(255)
#  tt_marketing_channel           :string(20)
#  terms_and_conditions           :boolean(1)
#  state                          :string(10)      default("created")
#  website                        :string(255)
#  is_booking_agent               :boolean(1)
#  frequency_of_shipping          :string(255)
#  show_names                     :boolean(1)      default(FALSE)
#  logo_file_name                 :string(255)
#  logo_content_type              :string(255)
#  logo_file_size                 :integer(4)
#  logo_updated_at                :datetime
#  generate_customer_invoices     :boolean(1)
#  generate_self_billing_invoices :boolean(1)
#  should_auto_book_requests      :boolean(1)
#  cst_number                     :string(25)
#  st_number                      :string(25)
#

