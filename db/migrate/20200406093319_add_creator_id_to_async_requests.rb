class AddCreatorIdToAsyncRequests < ActiveRecord::Migration
  def change
    add_column :async_requests, :creator_id, :integer
  end
end
