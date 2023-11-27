class AddDeliveryConfirmationCode < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :delivery_verification_code , :string, limit: 16
  end

  def down
    remove_column :transport_order_extensions, :delivery_verification_code
  end
end
