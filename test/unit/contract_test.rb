require 'test_helper'

class ContractTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end


# == Schema Information
#
# Table name: contracts
#
#  id                         :integer(4)      not null, primary key
#  name                       :string(255)
#  start_date                 :date
#  end_date                   :date
#  provided_service_option_id :integer(4)
#  created_at                 :datetime
#  updated_at                 :datetime
#  vendor_id                  :integer(4)
#  customer_id                :integer(4)
#  creator_company_id         :integer(4)
#  gc_or_lr_charge            :float
#  notes                      :text
#  credit_days                :integer(4)
#  is_shipper_risk            :boolean(1)      default(FALSE)
#  is_defined_by_consignment  :boolean(1)
#  response_id                :integer(4)
#  is_cost_plus_model         :boolean(1)      default(FALSE)
#  is_payment_passing_through :boolean(1)
#

