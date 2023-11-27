class AddColumnRegionalAndAreaOfficeToFacility < ActiveRecord::Migration
  def self.up
    add_column :facilities, :area_office_facility_id, :integer  unless column_exists?(:facilities, :area_office_facility_id)
    add_column :facilities, :regional_office_facility_id, :integer unless column_exists?(:facilities, :regional_office_facility_id)
  end

  def self.down
    remove_column :facilities, :area_office_facility_id if column_exists?(:facilities, :area_office_facility_id)
    remove_column :facilities, :regional_office_facility_id if column_exists?(:facilities, :regional_office_facility_id)
  end
end
