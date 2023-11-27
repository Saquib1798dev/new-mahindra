class AddImportExportLicensesToShippersTable < ActiveRecord::Migration
  def self.up
    add_column :companies, :import_license, :string
    add_column :companies, :export_license, :string
    remove_column :companies, :import_export_code
  end

  def self.down
    remove_column :companies, :import_license
    remove_column :companies, :export_license
    add_column :companies, :import_export_code, :string
  end
end
