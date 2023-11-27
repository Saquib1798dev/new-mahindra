require File.dirname(__FILE__) + '/../test_helper'

class ShipperTest < ActiveSupport::TestCase
  pending_test "write more tests for shipper" do
  end

  test "find_ship_to_and _ship_from_facilities_like" do
    s = companies(:flower)
    a = facilities(:fe_blr_address)
    assert s.present?
    assert a.present?

    assert s.find_ship_to_facilities_like('send').empty?
    assert s.find_ship_to_facilities_like('b').empty?
    assert s.find_ship_to_facilities_like('ba').empty?
    addresses = s.find_ship_to_facilities_like('ban')
    assert !addresses.empty?
    assert_equal 1, addresses.size
    assert_equal a, addresses.first

    assert s.find_ship_from_facilities_like('send').empty?
    assert s.find_ship_to_facilities_like('b').empty?
    assert s.find_ship_to_facilities_like('ba').empty?
    addresses = s.find_ship_to_facilities_like('ban')
    assert !addresses.empty?
    assert_equal 1, addresses.size
    assert_equal a, addresses.first
  end

  test "the state transitions" do
    s = companies(:eshop)
    assert s.created?

    assert s.approve
    assert !s.created?
    assert s.active?

    assert s.suspend
    assert !s.active?
    assert s.suspended?

    assert s.activate
    assert s.active?
    assert !s.suspended?

    assert s.decline
    assert !s.active?
    assert s.rejected?

    s = companies(:flower)
    assert s.active?
    assert s.suspend
    assert !s.active?
    assert s.suspended?

    assert s.decline
    assert !s.suspended?
    assert s.rejected?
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

