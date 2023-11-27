class MakeSubscribedUsersAListInSavedReports < ActiveRecord::Migration
  def up
  	add_column :saved_reports, :subscribed_users_list, :string, default: [].to_yaml
  end

  def down
    remove_column :saved_reports, :subscribed_users_list
  	
  end
end
