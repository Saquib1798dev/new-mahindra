class MakePrivilgeGroupAListInSavedReports < ActiveRecord::Migration
  def up
    add_column :saved_reports, :privilege_group_list, :string, default: [].to_yaml
    SavedReport.all.each { |r| r.update_attribute(:privilege_group_list, [r.privilege_group_id.to_s]) }
  end

  def down
    remove_column :saved_reports, :privilege_group_list
  end
end
