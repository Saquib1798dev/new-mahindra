class AddDeliveredThroughToTrExtension < ActiveRecord::Migration
  def change
    add_column :transport_order_extensions, :delivered_through, :string
  end
end
