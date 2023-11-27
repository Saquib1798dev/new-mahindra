class AddTaxableFlagInContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :is_taxable, :boolean
  	services = Service.all.select{|s| s.tax_rate_hash.select{|k,v| v.to_f != 0.0 }.present? || s.tax_rate_hash(2).select{|k,v| v.to_f != 0.0 }.present?}
  	services.map(&:id).each do |s_id|
  		Contract.where(is_taxable: nil).joins(provided_service_option: :provided_service).where("provided_services.service_tax_exempt = ? AND provided_services.service_id = ?", false, s_id).update_all(is_taxable: true)

  		cts = Contract.where(is_taxable: nil).joins(provided_service_option: :provided_service).where("provided_services.service_tax_exempt = ? AND provided_services.service_id in (?)", true, s_id)
  		cts.group_by{|c| [c.customer_id, c.vendor_id]}.each do |k, contracts|
  			relation_ship_rax_check = CompanyRelationship.where(customer_id: k.first, vendor_id: k.last, always_bill_with_service_tax: true).last
  			Contract.where(id: contracts.map(&:id)).update_all(is_taxable: true) if relation_ship_rax_check.present?
  		end
  	end
  	Contract.where(is_taxable: nil).update_all(is_taxable: false)
  end

  def down
    remove_column :contracts, :is_taxable
  end
end
