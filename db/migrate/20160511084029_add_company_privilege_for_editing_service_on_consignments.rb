class AddCompanyPrivilegeForEditingServiceOnConsignments < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: 'can_edit_service_on_consignments', description: 'Can edit service on consignments', privilege_classification: 'Consignments')
  end

  def down
  end
end
