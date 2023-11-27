class AddLastEventAtForTransportOrders < ActiveRecord::Migration
  def up
  	add_column :transport_orders, :last_event_at, :datetime
  end

  def down
  end
end
