class AddDeliveryCodesInTransportOrders < ActiveRecord::Migration
  def up
    add_column :transport_orders, :reason_for_delay, :integer
    add_column :transport_orders, :reason_for_delay_text, :string
  end

  def down
    remove_column :transport_orders, :reason_for_delay
    remove_column :transport_orders, :reason_for_delay_text
  end
end
