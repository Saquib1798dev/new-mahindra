class AddPrivilegeForConsignmentDataSecurity < ActiveRecord::Migration
  def up
  	scaf_cp = CompanyPrivilege.create(name: 'search_consignment_across_facilities', description: 'Can search consignments acrosss facilities', privilege_classification: 'Consignments')
    
    sc_cp_id = CompanyPrivilege.find_by_name("search_consignments").try(:id)

    if sc_cp_id.present?
      SubscribedCompanyPrivilege.where(company_privilege_id: sc_cp_id).map do |scp|
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: scaf_cp.id)
      end
  
      SubscribedPrivilege.where(privilege_id: sc_cp_id).map do |sp|
        SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: scaf_cp.id)
      end
    end
  end

  def down
    scaf_cp_id = CompanyPrivilege.find_by_name("search_consignment_across_facilities").id

    if scaf_cp_id.present? 
      SubscribedCompanyPrivilege.where(company_privilege_id: scaf_cp_id).map(&:destroy)
      SubscribedPrivilege.where(privilege_id: scaf_cp_id).map(&:destroy)
    end
    CompanyPrivilege.where(name: "search_consignment_across_facilities").map(&:destroy)
  end
end
