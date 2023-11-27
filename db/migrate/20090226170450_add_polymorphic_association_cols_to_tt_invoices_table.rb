class AddPolymorphicAssociationColsToTtInvoicesTable < ActiveRecord::Migration
  def self.up
    remove_column :tt_invoices, :quote_tenders_response_id
    add_column :tt_invoices, :payable_type, :string
    add_column :tt_invoices, :payable_id, :integer
  end

  def self.down
  end
end
