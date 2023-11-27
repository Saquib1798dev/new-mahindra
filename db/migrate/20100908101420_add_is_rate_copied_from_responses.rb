class AddIsRateCopiedFromResponses < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :is_rate_copied_from_response, :boolean
  end

  def self.down
    remove_column :transport_orders, :is_rate_copied_from_response
  end
end
