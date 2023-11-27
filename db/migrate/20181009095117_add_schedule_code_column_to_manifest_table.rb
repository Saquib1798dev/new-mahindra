class AddScheduleCodeColumnToManifestTable < ActiveRecord::Migration
  def up
    add_column :manifests, :schedule_code, :string unless column_exists?(:manifests, :schedule_code)
  end

  def down 
    remove_column :manifests, :schedule_code if column_exists?(:manifests, :schedule_code)
  end
end
