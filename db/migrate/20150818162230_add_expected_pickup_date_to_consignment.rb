class AddExpectedPickupDateToConsignment < ActiveRecord::Migration
  def change
    add_column :transport_orders, "pickup_expected_at", :datetime
  end
end
