class AddCompanyPrivilegeForAddLrChallan < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: 'add_consignment_from_challan', description: 'Can Add consignment from challan', privilege_classification: 'Consignments')
  end

  def down
    CompanyPrivilege.find_by_name('add_consignment_from_challan').try(:destroy)
  end
end
