class AddColumnIsActiveToScheduledPulseTable < ActiveRecord::Migration
  def up
    add_column :scheduled_pulses, :is_active, :boolean, default: true unless column_exists?(:scheduled_pulses, :is_active)
    add_column :scheduled_pulses, :additional_recepients, :string unless column_exists?(:scheduled_pulses, :additional_recepients)
    add_column :scheduled_pulses, :customer_recepients, :string unless column_exists?(:scheduled_pulses, :customer_recepients)
  end

  def down
    [:is_active, :additional_recepients, :customer_recepients].each do |col_name|
      remove_column :scheduled_pulses, col_name.to_sym if column_exists?(:scheduled_pulses, col_name.to_sym)
    end
  end
end
