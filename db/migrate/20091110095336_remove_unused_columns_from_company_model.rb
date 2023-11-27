class RemoveUnusedColumnsFromCompanyModel < ActiveRecord::Migration
  def self.up
    remove_column :companies, :is_road
    remove_column :companies, :is_air
    remove_column :companies, :is_sea
    remove_column :companies, :shipper_charge_category_id
    remove_column :companies, :business_type
    remove_column :companies, :is_importer
    remove_column :companies, :is_exporter
    remove_column :companies, :domestic_annual_freight_spend
    remove_column :companies, :international_annual_freight_spend
    remove_column :companies, :international_freight_spend_type
    remove_column :companies, :type_of_product_shipped
    remove_column :companies, :average_number_of_domestic_shipments_per_month
    remove_column :companies, :average_number_of_international_shipments_per_month
    remove_column :companies, :import_license
    remove_column :companies, :export_license
    remove_column :companies, :shipper_services

    remove_column :facilities, :country_id
    remove_column :facilities, :nearest_airport_id
    
    change_column :facilities, :city, :string, :limit => 50
  end

  def self.down
  end
end
