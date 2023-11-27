class AddConsignmentPrivilegeToCreateChallan < ActiveRecord::Migration
  def up 
    cp = CompanyPrivilege.where(name: 'create_challan_against_internal_consignment', description: 'Can create challan against internal consignment', privilege_classification: 'Consignments')
    CompanyPrivilege.create!(name: 'create_challan_against_internal_consignment', description: 'Can create challan against internal consignment', privilege_classification: 'Consignments') unless cp.present?
  end

  def down
    CompanyPrivilege.where(name: 'create_challan_against_internal_consignment', description: 'Can create challan against internal consignment', privilege_classification: 'Consignments').try(:destroy)
  end

end
