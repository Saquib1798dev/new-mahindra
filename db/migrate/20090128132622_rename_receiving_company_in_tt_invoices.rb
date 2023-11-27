class RenameReceivingCompanyInTtInvoices < ActiveRecord::Migration
  def self.up
    rename_column :tt_invoices, :receiving_company, :receiving_company_id
  end

  def self.down
    rename_column :tt_invoices, :receiving_company_id, :receiving_company
  end
end
