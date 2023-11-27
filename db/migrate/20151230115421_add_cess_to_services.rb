class AddCessToServices < ActiveRecord::Migration
  def change
    add_column :services, :rate1_cess1_name, :string, limit: 256
    add_column :services, :rate1_cess1_rate, :float, default: 0.0
    add_column :services, :rate1_cess2_name, :string, limit: 256
    add_column :services, :rate1_cess2_rate, :float, default: 0.0
    add_column :services, :rate2_cess1_name, :string, limit: 256
    add_column :services, :rate2_cess1_rate, :float, default: 0.0
    add_column :services, :rate2_cess2_name, :string, limit: 256
    add_column :services, :rate2_cess2_rate, :float, default: 0.0
    add_column :charge_line_items, :is_tax_line, :boolean, default: false
    add_column :invoice_charge_line_items, :cess1_name, :string, limit: 256
    add_column :invoice_charge_line_items, :cess1_amount, :decimal, :precision => 12, :scale => 3
    add_column :invoice_charge_line_items, :cess2_name, :string, limit: 256
    add_column :invoice_charge_line_items, :cess2_amount, :decimal, :precision => 12, :scale => 3

    ChargeLineItem.where(description: 'service_tax').update_all(is_tax_line: true)
  end
end
