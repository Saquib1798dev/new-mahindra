class RemoveIsTtFromUsers < ActiveRecord::Migration
  def self.up
    remove_column :companies, :is_tt
  end

  def self.down
    add_column :companies, :is_tt, :boolean
  end
end
