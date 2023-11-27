class AddCompanyPrivilegeForSearchingConsignments < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: 'search_consignments', description: 'Can search consignments', privilege_classification: 'Consignments')
  end

  def down
  end
end
