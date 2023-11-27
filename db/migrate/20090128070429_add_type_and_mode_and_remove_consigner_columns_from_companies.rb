class AddTypeAndModeAndRemoveConsignerColumnsFromCompanies < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_road, :boolean
    add_column :companies, :is_air, :boolean
    add_column :companies, :is_sea, :boolean
    add_column :companies, :import_export_code, :string
    add_column :companies, :primary_user_id, :integer
    add_column :companies, :primary_facility_id, :integer
    add_column :companies, :type, :string
    remove_column :companies, :is_consigner
    remove_column :companies, :is_consignee
    remove_column :companies, :is_transporter
  end

  def self.down
    remove_column :companies, :is_road
    remove_column :companies, :is_air
    remove_column :companies, :is_sea
    remove_column :companies, :import_export_code
    remove_column :companies, :primary_user_id
    remove_column :companies, :primary_facility_id
    remove_column :companies, :type
    add_column :companies, :is_consigner, :boolean
    add_column :companies, :is_consignee, :boolean
    add_column :companies, :is_transporter, :boolean
  end
end
