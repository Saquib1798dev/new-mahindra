class UpdateReturnReasonCodeColumnOnTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :return_reason_code_id, :integer unless column_exists?(:transport_order_extensions, :return_reason_code_id)
  end

  def down
    remove_column :transport_order_extensions, :return_reason_code_id if column_exists?(:transport_order_extensions, :return_reason_code_id)
  end
end
