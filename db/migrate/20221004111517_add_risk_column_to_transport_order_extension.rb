class AddRiskColumnToTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :risk_at, :string, default: nil, :limit => 25 unless column_exists?(:transport_order_extensions, :risk_at)
  end

  def down
    remove_column :transport_order_extensions, :risk_at if column_exists?(:transport_order_extensions, :risk_at)
  end
end
