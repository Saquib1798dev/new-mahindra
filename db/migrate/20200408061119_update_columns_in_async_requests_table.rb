class UpdateColumnsInAsyncRequestsTable < ActiveRecord::Migration
  def self.up
    add_column :async_requests, :remarks, :string unless column_exists?(:async_requests, :remarks)
  	remove_column :async_requests, :string 
  	remove_column :async_requests, :model_name
  end

  def self.down
    remove_column :async_requests, :remarks 
    add_column :async_requests, :string, :string 
    add_column :async_requests, :model_name, :string
  end
end
