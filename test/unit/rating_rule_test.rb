require 'test_helper'

class RatingRuleTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: rating_rules
#
#  id                                      :integer(4)      not null, primary key
#  lane_service_id                         :integer(4)
#  contract_id                             :integer(4)
#  min_charges                             :float
#  fixed_charges_per_unit                  :float
#  forward_transportation_charges_per_unit :float
#  unit                                    :string(255)
#  rating_rule_logic                       :text
#  created_at                              :datetime
#  updated_at                              :datetime
#  is_for_full_load                        :boolean(1)      default(FALSE)
#  serviced_truck_category_id              :integer(4)
#  lower_unit_limit                        :float
#  higher_unit_limit                       :float
#  detention_charges                       :float
#  number_of_free_detention_days           :integer(4)
#  facility_category_id                    :integer(4)
#  charge_type                             :string(30)
#

