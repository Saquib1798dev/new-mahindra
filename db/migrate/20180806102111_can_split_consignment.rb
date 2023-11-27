class CanSplitConsignment < ActiveRecord::Migration
  def up
  	ct_cpid = CompanyPrivilege.find_by_name("edit_consignment_after_dispatch").try(:id)
  	mt_cpid = CompanyPrivilege.create(name: "can_split_draft_consignment", description: "Can Split Draft Consignment", privilege_classification: "Mobile - Browser").try(:id)
  	if mt_cpid.present?
	  	ct_cid_hash  = SubscribedCompanyPrivilege.where(company_privilege_id: ct_cpid).all.map{|scp| {company_id: scp.company_id, company_privilege_id: mt_cpid}}
	  	SubscribedCompanyPrivilege.create(ct_cid_hash)
	  	ct_pid_hash = SubscribedPrivilege.where(privilege_id: ct_cpid).all.map{|sp| {privilege_group_id: sp.privilege_group_id, privilege_id: mt_cpid}}
	  	SubscribedPrivilege.create(ct_pid_hash)
	end
  end

  def down
  	CompanyPrivilege.find_by_name('can_split_draft_consignment').try(:destroy)
  end
end
