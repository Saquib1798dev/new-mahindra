class RenameConsigneeNameToConsingeeCompanyName < ActiveRecord::Migration
  def self.up
    rename_column :quotes, :consignee_name, :consignee_company_name
  end

  def self.down
    rename_column :quotes, :consignee_company_name, :consignee_name
  end
end
