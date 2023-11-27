class AddLandlineNumberToUser < ActiveRecord::Migration
  def self.up
  	add_column :users, :landline_number, :string, :limit => 20
  end

  def self.down
  	remove_column :users, :landline_number
  end
end
