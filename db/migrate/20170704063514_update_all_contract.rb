class UpdateAllContract < ActiveRecord::Migration
  def up
  	Contract.where(when_to_invoice: Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD).update_all(when_to_invoice:Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL)
  end

  def down  	
  	Contract.where(when_to_invoice: Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL).update_all(when_to_invoice:Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD)
  end
end
