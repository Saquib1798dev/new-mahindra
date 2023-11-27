class AddTaxColumnsInCompaniesAndFacilities < ActiveRecord::Migration
  def self.up
    add_column :companies, :cst_number,  :string, :limit => 25
    add_column :companies, :st_number,   :string, :limit => 25
    add_column :facilities,:tin,         :string, :limit => 25
  end

  def self.down
    remove_column :companies, :cst_number
    remove_column :companies, :st_number
    remove_column :facilities,:tin
  end
end
