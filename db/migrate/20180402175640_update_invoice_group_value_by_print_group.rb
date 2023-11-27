class UpdateInvoiceGroupValueByPrintGroup < ActiveRecord::Migration
  def self.up
  	Invoice.where("(invoice_group = '' or invoice_group is null) and (print_group != '' and print_group is not null)").update_all("invoice_group=print_group")
  end
end
