class UpdateIsInvoiceFacilityTrue < ActiveRecord::Migration
  def up
  	fids = Contract.select([:invoice_from_id, :invoice_to_id]).map{|c| [c.invoice_from_id, c.invoice_to_id]}.flatten.compact.uniq
  	Facility.where(id: fids).update_all(is_invoice_facility: true) 
  end

  def down
  end
end
