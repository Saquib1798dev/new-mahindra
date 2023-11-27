class DropIsPrimaryColumnFromUser < ActiveRecord::Migration
  def self.up
    remove_column :users, :is_primary
  end

  def self.down
    add_column :users, :is_primary , :boolean
  end
end
