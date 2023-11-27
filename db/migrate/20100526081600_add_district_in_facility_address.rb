class AddDistrictInFacilityAddress < ActiveRecord::Migration
  def self.up
    add_column :facilities, :district, :string, :limit => 30
  end

  def self.down
    remove_column :facilities, :district
  end
end
