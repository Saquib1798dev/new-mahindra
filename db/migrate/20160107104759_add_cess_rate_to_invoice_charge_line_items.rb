class AddCessRateToInvoiceChargeLineItems < ActiveRecord::Migration
  def change
    add_column :invoice_charge_line_items, :cess1_rate, :float, default: 0.0
    add_column :invoice_charge_line_items, :cess2_rate, :float, default: 0.0
  end
end
