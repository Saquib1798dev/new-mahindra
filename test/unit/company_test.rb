require File.dirname(__FILE__) + '/../test_helper'

class CompanyTest < ActiveSupport::TestCase
  test "should be invalid without name" do
    assert_no_difference 'Company.count' do
      f = Company.new(valid_company_attributes.except(:name))
      assert f.invalid?
      assert !f.save
      assert f.errors.on(:name)
    end
  end

  test "should be invalid without terms_and_conditions" do
    assert_no_difference 'Company.count' do
      f = Company.new(valid_company_attributes.except(:terms_and_conditions))
      f.terms_and_conditions = false
      assert f.invalid?
      assert !f.save
      assert f.errors.on(:terms_and_conditions)
    end
  end

  test "should create a valid" do
    assert_difference 'Company.count' do
      f = Company.new(valid_company_attributes)
      assert f.valid?
      assert f.save
      assert f.errors.empty?
      assert 'CHAMBAL FERTILISERS', f.name
    end
  end

  protected
  def valid_company_attributes
    { :name => 'Chambal Fertilisers', :terms_and_conditions => true }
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

