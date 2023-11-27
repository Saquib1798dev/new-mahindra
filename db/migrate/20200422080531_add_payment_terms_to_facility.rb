class AddPaymentTermsToFacility < ActiveRecord::Migration
  def up
    add_column "facilities", "payment_terms", :string unless column_exists?(:facilities, :payment_terms)
  end

  def down
    remove_column "facilities", "payment_terms"
  end
end
