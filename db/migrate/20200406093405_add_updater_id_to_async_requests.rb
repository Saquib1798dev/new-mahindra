class AddUpdaterIdToAsyncRequests < ActiveRecord::Migration
  def change
    add_column :async_requests, :updater_id, :integer
  end
end
