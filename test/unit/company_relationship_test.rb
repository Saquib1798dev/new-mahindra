require 'test_helper'

class CompanyRelationshipTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: company_relationships
#
#  id                  :integer(4)      not null, primary key
#  vendor_id           :integer(4)
#  customer_id         :integer(4)
#  is_primary_customer :boolean(1)      default(FALSE)
#  created_at          :datetime
#  updated_at          :datetime
#  creator_id          :integer(4)
#  updater_id          :integer(4)
#

