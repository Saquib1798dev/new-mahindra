class AddColumnEwbLocationToEwayApisTable < ActiveRecord::Migration
  def up
    add_column :eway_apis, :last_known_location, :string unless column_exists?(:eway_apis, :last_known_location)
    add_column :eway_apis, :is_completed, :boolean, default: false unless column_exists?(:eway_apis, :is_completed)
  end

  def down
    remove_column :eway_apis, :last_known_location if column_exists?(:eway_apis, :last_known_location)
    remove_column :eway_apis, :is_completed if column_exists?(:eway_apis, :is_completed)
  end
end
