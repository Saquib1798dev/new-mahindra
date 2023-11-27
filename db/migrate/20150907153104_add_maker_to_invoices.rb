class AddMakerToInvoices < ActiveRecord::Migration
  def change
    add_column :invoices, "maker", :string, default: "auto"
  end
end
