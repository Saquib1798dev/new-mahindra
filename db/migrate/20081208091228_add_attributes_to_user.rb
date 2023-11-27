class AddAttributesToUser < ActiveRecord::Migration
  def self.up
    add_column :users, :name, :string, :limit => 40
    add_column :users, :mobile_number, :string, :limit => 20
    add_column :users, :company_id, :integer
    add_column :users, :facility_id, :integer
  end

  def self.down
    remove_column :users, :name
    remove_column :users, :mobile_number
    remove_column :users, :company_id
    remove_column :users, :facility_id
  end
end
