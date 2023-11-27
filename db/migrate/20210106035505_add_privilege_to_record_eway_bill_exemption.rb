class AddPrivilegeToRecordEwayBillExemption < ActiveRecord::Migration
  def up
		record_eway_bill_exemption = CompanyPrivilege.find_by_name('can_record_eway_bill_exemption')
		record_eway_bill_exemption = CompanyPrivilege.create(name: "can_record_eway_bill_exemption",description: "Can Record Eway Bill Exemption", privilege_classification: "Consignments") unless record_eway_bill_exemption.present?
		cp_ids  = CompanyPrivilege.where(name: ["edit_consignment_before_dispatch","edit_consignment_after_dispatch"]).pluck(:id)

		scp_ids  = SubscribedCompanyPrivilege.where(company_privilege_id: cp_ids).map(&:company_id).uniq
		sp_ids = SubscribedPrivilege.where(privilege_id: cp_ids).pluck(:privilege_group_id).uniq

		scp_ids.map{ |scp_id| SubscribedCompanyPrivilege.create!(company_id: scp_id, company_privilege_id: record_eway_bill_exemption.id) unless SubscribedCompanyPrivilege.where(company_id: scp_id, company_privilege_id: record_eway_bill_exemption.id).present? }
		sp_ids.map{ |sp_id| SubscribedPrivilege.create!(privilege_group_id: sp_id, privilege_id: record_eway_bill_exemption.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: sp_id, privilege_id: record_eway_bill_exemption.id).present? }
  end

  def down
  	CompanyPrivilege.find_all_by_name('can_record_eway_bill_exemption').map(&:destroy)
  end
end
