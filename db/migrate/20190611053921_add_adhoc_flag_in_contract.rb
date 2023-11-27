class AddAdhocFlagInContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :is_adhoc, :boolean, default: false unless column_exists?(:contracts, :is_adhoc)
  end

  def down
  	remove_column :contracts, :is_adhoc if column_exists?(:contracts, :is_adhoc)
  end
end
