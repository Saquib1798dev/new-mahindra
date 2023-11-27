require 'test_helper'

class SubscribedCompanyPrivilegeTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: subscribed_company_privileges
#
#  id                   :integer(4)      not null, primary key
#  company_id           :integer(4)
#  company_privilege_id :integer(4)
#  created_at           :datetime
#  updated_at           :datetime
#

