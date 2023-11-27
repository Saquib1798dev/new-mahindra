class AddPrivilegeToManageReCreateTask < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'can_recreate_task', privilege_classification: 'Tasks')
    CompanyPrivilege.create(description: 'Can Re-Request For Approval', name: 'can_recreate_task', privilege_classification: 'Tasks') unless cp.present?
  end

  def down
    CompanyPrivilege.where(name: 'can_recreate_task', privilege_classification: 'Tasks').map(&:destroy)
  end
end
