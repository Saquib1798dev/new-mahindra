class AddcodReferenceInTransportOrderExtension < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :cod_payment_reference, :string
  end

  def down
  	remove_column :transport_order_extensions, :cod_payment_reference
  end
end
