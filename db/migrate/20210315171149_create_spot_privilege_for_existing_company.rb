class CreateSpotPrivilegeForExistingCompany < ActiveRecord::Migration
  def up
	cp = CompanyPrivilege.where(name: 'can_mark_as_market_vehicle').last

	pg_names = ['edit_charges', 'create_challan_against_consignment', 'create_challan_against_trip', 'create_challan_against_request']
	cpl = CompanyPrivilege.where(name: pg_names)

	sc_ids  = SubscribedCompanyPrivilege.where(company_privilege_id: cp.id).map(&:company_id).uniq
	spg_ids = SubscribedPrivilege.where(privilege_id: cp.id).map(&:privilege_group_id).uniq

	c_ids  = SubscribedCompanyPrivilege.where(company_privilege_id: cpl.map(&:id)).map(&:company_id).uniq
	pg_ids = SubscribedPrivilege.where(privilege_id: cpl.map(&:id)).map(&:privilege_group_id).uniq

	comp_ids = c_ids - sc_ids
	prg_ids = pg_ids - spg_ids

	comp_ids.each do |cid|
		SubscribedCompanyPrivilege.create!(company_id: cid, company_privilege_id: cp.id)
	end

	prg_ids.each do |pid|
		SubscribedPrivilege.create!(privilege_group_id: pid, privilege_id: cp.id, privilege_type: "CompanyPrivilege")
	end  	
  end

  def down
  	cp = CompanyPrivilege.where(name: 'can_mark_as_market_vehicle').last
  	SubscribedCompanyPrivilege.where(company_privilege_id: cp.id).map(&:destroy)
  	SubscribedPrivilege.where(privilege_id: cp.id).map(&:destroy)  	
  end
end
