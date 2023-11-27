class AddFacilityToSubscribedDrivers < ActiveRecord::Migration
  def change
    add_column :subscribed_drivers, :facility_id, :integer unless column_exists?(:subscribed_drivers, :facility_id)
    add_index :subscribed_drivers, :facility_id unless index_exists?(:subscribed_drivers, :facility_id)
  end
end
