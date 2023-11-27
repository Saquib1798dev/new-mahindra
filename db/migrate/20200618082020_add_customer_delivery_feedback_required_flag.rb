class AddCustomerDeliveryFeedbackRequiredFlag < ActiveRecord::Migration
  def up
  	add_column :companies, :customer_delivery_feedback_required, :boolean, :default => false  unless column_exists?(:companies, :customer_delivery_feedback_required)
  end

  def down
  	remove_column :companies, :customer_delivery_feedback_required if column_exists?(:companies, :customer_delivery_feedback_required)
  end
end
