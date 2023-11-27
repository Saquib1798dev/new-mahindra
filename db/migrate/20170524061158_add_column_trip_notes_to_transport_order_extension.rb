class AddColumnTripNotesToTransportOrderExtension < ActiveRecord::Migration
  def self.up
    add_column :transport_order_extensions, :trip_notes, :string
  end

  def self.down
    remove_column :transport_order_extensions, :trip_notes
  end
end
