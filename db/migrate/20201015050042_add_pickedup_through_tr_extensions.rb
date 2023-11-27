class AddPickedupThroughTrExtensions < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :pickedup_through, :string unless column_exists?(:transport_order_extensions, :pickedup_through)
  end

  def down
  	remove_column :transport_order_extensions, :pickedup_through if column_exists?(:transport_order_extensions, :pickedup_through)
  end
end
