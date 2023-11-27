class AddStateToShippers < ActiveRecord::Migration
  def self.up
    add_column :companies, :state, :string, :limit => 10, :default => "created"
    remove_column :companies, :is_active
  end

  def self.down
    remove_column :companies, :state
    add_column :companies, :is_active, :boolean
  end
end
