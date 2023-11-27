class ReprocessableApiPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage Reprocessable API Requests' , name: 'manage_reprocessable_api_requests', privilege_classification: nil)
  end

  def down
    CompanyPrivilege.where(description: 'Can Manage Reprocessable API Requests' , name: 'manage_reprocessable_api_requests', privilege_classification: nil).map(&:destroy)
  end
end
