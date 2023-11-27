class AddPaymentTermsToServiceProviders < ActiveRecord::Migration
  def up
    add_column "companies", "payment_terms", :string unless column_exists?(:companies, :payment_terms)
  end

  def down
    remove_column "companies", "payment_terms"
  end
end
