class AddNameToAsyncRequests < ActiveRecord::Migration
   def self.up
    add_column :async_requests, :name, :string unless column_exists?(:async_requests, :name)
  end

  def self.down
    remove_column :async_requests, :name 
  end
end
