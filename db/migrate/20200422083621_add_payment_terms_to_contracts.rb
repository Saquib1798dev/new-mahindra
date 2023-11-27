class AddPaymentTermsToContracts < ActiveRecord::Migration
  def up
    add_column "contracts", "payment_terms", :string unless column_exists?(:contracts, :payment_terms)
  end

  def down
    remove_column "contracts", "payment_terms"
  end
end
