class AlterColumnTypeEwayBillExpiryDateInConsignmentInvoice < ActiveRecord::Migration
  def up
    change_column :consignment_invoices, :eway_bill_expiry_date, :datetime
  end

  def down
    change_column :consignment_invoices, :eway_bill_expiry_date, :date
  end
end
