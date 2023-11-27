class AddColumnCheckListHeaders < ActiveRecord::Migration
  def self.up
	add_column :check_list_headers, :status, :string, :default => 'Active'
  end

  def self.down
  	remove_column :check_list_headers, :status
  end
end
