class AddPaymentTermsToInvoice < ActiveRecord::Migration
  def up
    add_column "invoices", "payment_terms", :string unless column_exists?(:invoices, :payment_terms)
  end

  def down
    remove_column "invoices", "payment_terms"
  end
end
