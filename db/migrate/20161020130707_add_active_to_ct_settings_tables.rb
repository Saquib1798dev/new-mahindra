class AddActiveToCtSettingsTables < ActiveRecord::Migration
  def change
    add_column :ct_groups, :active, :boolean, default: true
    add_column :ct_shifts, :active, :boolean, default: true
    add_column :ct_task_types, :active, :boolean, default: true
    add_column :ct_task_calendars, :active, :boolean, default: true
    add_column :ct_tracking_rules, :active, :boolean, default: true
  end
end
