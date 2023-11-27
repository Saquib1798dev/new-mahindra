class AddFilterToUsersTable < ActiveRecord::Migration
  def self.up
    add_column :users, :filter, :string
    remove_column :users, :company_id
    remove_column :users, :phone_number
  end

  def self.down
    remove_column :users, :filter
    add_column :users, :company_id, :integer
  end
end
