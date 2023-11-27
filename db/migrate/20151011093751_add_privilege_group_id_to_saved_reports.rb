class AddPrivilegeGroupIdToSavedReports < ActiveRecord::Migration
  def change
    add_column :saved_reports, :privilege_group_id, :integer
  end
end
