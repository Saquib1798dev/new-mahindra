class AddReasonCodesInTransportOrders < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :reason_for_canceling, :integer
    add_column :transport_orders, :reason_for_canceling_additional_text, :string
  end

  def self.down
    remove_column :transport_orders, :reason_for_canceling
    remove_column :transport_orders, :reason_for_canceling_additional_text
  end
end
