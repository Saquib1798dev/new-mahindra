class AddDeliveryAttemptReasonCodeForDeliveryAttempt < ActiveRecord::Migration
  def up
  	unless column_exists?(:transport_order_extensions,:delivery_attempt_reason_code_id)
  	   add_column :transport_order_extensions, :delivery_attempt_reason_code_id, :integer
  	end
  end
  def down
  	if column_exists?(:transport_order_extensions,:delivery_attempt_reason_code_id)
  		remove_column :transport_order_extensions,:delivery_attempt_reason_code_id
  	end
  end
end
