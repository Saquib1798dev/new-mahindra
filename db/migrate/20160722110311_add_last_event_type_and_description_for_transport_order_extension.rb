class AddLastEventTypeAndDescriptionForTransportOrderExtension < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :last_event_type, :string
  	add_column :transport_order_extensions, :last_event_description, :string
  end

  def down
  	remove_column :transport_order_extensions, :last_event_type
  	remove_column :transport_order_extensions, :last_event_description
  end
end
