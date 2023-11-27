class ChangeConsignorCompanyNameType < ActiveRecord::Migration
  def self.up
    remove_column :quotes, :consignor_company_name
    add_column :quotes, :consignor_company_name, :string
  end

  def self.down
  end
end
