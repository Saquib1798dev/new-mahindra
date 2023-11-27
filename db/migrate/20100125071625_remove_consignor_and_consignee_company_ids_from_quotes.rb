class RemoveConsignorAndConsigneeCompanyIdsFromQuotes < ActiveRecord::Migration
  def self.up
    remove_column :quotes, :consignor_company_id
    remove_column :quotes, :consignee_company_id
  end

  def self.down
    add_column :quotes, :consignor_company_id, :integer
    add_column :quotes, :consignee_company_id, :integer
  end
end
