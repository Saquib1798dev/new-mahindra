class UpdateReturnReasonCodeColumn < ActiveRecord::Migration
  def up
    remove_column :transport_orders, :return_reason_code_id if column_exists?(:transport_orders, :return_reason_code_id)
  end

  def down
    add_column :transport_orders, :return_reason_code_id, :integer unless column_exists?(:transport_orders, :return_reason_code_id)
  end
end
