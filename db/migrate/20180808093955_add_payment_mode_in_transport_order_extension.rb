class AddPaymentModeInTransportOrderExtension < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :is_cod_payment_received, :boolean, default: false
  	add_column :transport_order_extensions, :cod_payment_mode, :string
  end

  def down
  	remove_column :transport_order_extensions, :is_cod_payment_received
  	remove_column :transport_order_extensions, :cod_payment_mode
  end
end
