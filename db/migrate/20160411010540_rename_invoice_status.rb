class RenameInvoiceStatus < ActiveRecord::Migration
  def up
    Invoice.where(status: 'created').update_all(status: 'prepared')
  end

  def down
    Invoice.where(status: 'prepared').update_all(status: 'created')
  end
end
