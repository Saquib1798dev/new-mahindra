class PrivilegeForIndentAdditionalRef < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage Indent Additional References' , name: 'manage_request_additional_ref', privilege_classification: 'Pick up Request')
  end

  def down
    CompanyPrivilege.where(name: 'manage_request_additional_ref', privilege_classification: 'Pick up Request').map(&:destroy)
  end
end
