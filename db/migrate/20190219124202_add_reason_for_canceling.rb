class AddReasonForCanceling < ActiveRecord::Migration
  def up
  add_column :transport_order_extensions, :reason_for_canceling_text, :string unless column_exists?(:transport_order_extensions, :reason_for_canceling_text)
  end

  def down
  remove_column :transport_order_extensions, :reason_for_canceling_text if column_exists?(:transport_order_extensions, :reason_for_canceling_text)
  end
end
