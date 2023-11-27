class AddCurrentBranchColumnToPods < ActiveRecord::Migration
  def self.up
   add_column :pods, :current_branch_id, :integer
  end

  def self.down
   remove_column :pods, :current_branch_id 
  end
end
