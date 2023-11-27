class PrivilegeForLrAdditionalRef < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage Consignment Additional References' , name: 'manage_consignment_additional_ref', privilege_classification: 'Consignments')
  end

  def down
    CompanyPrivilege.where(name: 'manage_consignment_additional_ref', privilege_classification: 'Consignments').map(&:destroy)
  end

end
