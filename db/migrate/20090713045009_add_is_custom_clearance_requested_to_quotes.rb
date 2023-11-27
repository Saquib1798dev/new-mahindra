class AddIsCustomClearanceRequestedToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :is_custom_clearance_required, :boolean, :default => false
  end

  def self.down
    remove_column :quotes, :is_custom_clearance_required
  end
end
