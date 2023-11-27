class AddUserIdToSubscribedDriver < ActiveRecord::Migration
  def change
  	add_column :subscribed_drivers, :user_id, :integer
  end
end
