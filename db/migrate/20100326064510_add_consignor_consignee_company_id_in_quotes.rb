class AddConsignorConsigneeCompanyIdInQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :consignor_company_id, :integer
    add_column :quotes, :consignee_company_id, :integer
  end

  def self.down
    remove_column :quotes, :consignor_company_id
    remove_column :quotes, :consignee_company_id
  end
end
