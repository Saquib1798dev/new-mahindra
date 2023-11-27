class AddMatchingContractToInvoices < ActiveRecord::Migration
  def self.up
    add_column :invoices, :matching_contract_id, :integer
  end

  def self.down
    remove_column :invoices, :matching_contract_id
  end
end
