class AddPaymentTermsAndOriginalShipperToContract < ActiveRecord::Migration
  def up
    unless column_exists?(:contracts, :payment_mode)
      add_column  :contracts,:payment_mode,:string
    end
    unless column_exists?(:contracts, :original_shipper_id)
      add_column  :contracts,:original_shipper_id,:integer
    end
    unless column_exists?(:contracts, :lane_id)
      add_column  :contracts,:lane_id,:integer
    end
  end
  def down
    if column_exists?(:contracts, :payment_mode)
      remove_column  :contracts,:payment_mode
    end
    if column_exists?(:contracts, :original_shipper_id)
      remove_column  :contracts,:original_shipper_id
    end
    unless column_exists?(:contracts, :lane_id)
      remove_column  :contracts,:lane_id
    end
  end
end
