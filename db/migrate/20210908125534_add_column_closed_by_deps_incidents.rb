class AddColumnClosedByDepsIncidents < ActiveRecord::Migration
  def up
    add_column :deps_incidents, :closed_by_uid, :integer unless column_exists?(:deps_incidents, :closed_by_uid) 
  end

  def down
    remove_column :deps_incidents, :closed_by_uid if column_exists?(:deps_incidents, :closed_by_uid) 
  end
end
