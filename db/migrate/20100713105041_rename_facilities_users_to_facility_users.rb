class RenameFacilitiesUsersToFacilityUsers < ActiveRecord::Migration
  def self.up
    rename_table :facilities_users, :facility_users
  end

  def self.down
    rename_table :facility_users, :facilities_users
  end
end
