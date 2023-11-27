class AddCustomerIdColumnToScheduledPulseTable < ActiveRecord::Migration
  def up
    add_column :scheduled_pulses, :customer_id, :integer unless column_exists?(:scheduled_pulses, :customer_id)
  end

  def down
    remove_column :scheduled_pulses, :customer_id if column_exists?(:scheduled_pulses, :customer_id)
  end
end
