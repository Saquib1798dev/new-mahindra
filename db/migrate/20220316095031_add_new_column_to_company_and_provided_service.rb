class AddNewColumnToCompanyAndProvidedService < ActiveRecord::Migration
  def up
    add_column :companies, :default_tds_percentage_id, :integer unless column_exists?(:companies, :default_tds_percentage_id)
    add_column :provided_services, :default_tds_percentage_id, :integer unless column_exists?(:provided_services, :default_tds_percentage_id)
  end

  def down
    remove_column :companies, :default_tds_percentage_id if column_exists?(:companies, :default_tds_percentage_id)
    remove_column :provided_services, :default_tds_percentage_id if column_exists?(:provided_services, :default_tds_percentage_id)
  end
end
