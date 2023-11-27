class AddAccountManagerToGroup < ActiveRecord::Migration
  def up
  	add_column :ct_groups, :account_manager_id, :integer
  end

  def down
  	remove_column :ct_groups, :account_manager_id
  end
end
