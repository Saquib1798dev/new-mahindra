require 'test_helper'

class InvoiceTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: invoices
#
#  id           :integer(4)      not null, primary key
#  number       :string(40)
#  invoice_date :datetime
#  due_date     :datetime
#  submitted_at :datetime
#  total_charge :float
#  status       :string(15)
#  customer_id  :integer(4)
#  vendor_id    :integer(4)
#  creator_id   :integer(4)
#  updater_id   :integer(4)
#  created_at   :datetime
#  updated_at   :datetime
#

