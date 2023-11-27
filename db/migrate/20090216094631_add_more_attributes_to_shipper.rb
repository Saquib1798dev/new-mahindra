class AddMoreAttributesToShipper < ActiveRecord::Migration
  def self.up
    change_table :companies do |t|
      t.string :business_type, :limit => 20
      t.boolean :is_importer
      t.boolean :is_exporter
      t.string :domestic_annual_freight_spend, :limit => 20
      t.string :international_annual_freight_spend, :limit => 20
      t.string :international_freight_spend_type, :limit => 10
      t.string :type_of_product_shipped, :limit => 20
      t.string :average_number_of_domestic_shipments_per_month, :limit => 10
      t.string :average_number_of_international_shipments_per_month, :limit => 10
      t.string :how_did_you_hear_about_us, :limit => 10
      t.boolean :terms_and_conditions
    end
  end

  def self.down
      remove_column :companies, :business_type
      remove_column :companies, :is_importer
      remove_column :companies, :is_exporter
      remove_column :companies, :domestic_annual_freight_spend
      remove_column :companies, :international_annual_freight_spend
      remove_column :companies, :international_freight_spend_type
      remove_column :companies, :type_of_product_shipped
      remove_column :companies, :average_number_of_domestic_shipments_per_month
      remove_column :companies, :average_number_of_international_shipments_per_month
      remove_column :companies, :how_did_you_hear_about_us
      remove_column :companies, :terms_and_conditions
  end
end
