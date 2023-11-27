class AddLrInvoiceNumberUniquenessByToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :lr_invoice_number_uniqueness_by, :text
  end

  def down
    remove_column :companies, :lr_invoice_number_uniqueness_by
  end
end
