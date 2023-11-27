class AddAttemptCountInTransportOrder < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :pickup_attempt_count, :integer
  	add_column :transport_order_extensions, :delivery_attempt_count, :integer
  end

  def down
  	remove_column :transport_order_extensions, :pickup_attempt_count
  	remove_column :transport_order_extensions, :delivery_attempt_count
  end
end
