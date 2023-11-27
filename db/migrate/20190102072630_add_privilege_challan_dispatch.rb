class AddPrivilegeChallanDispatch < ActiveRecord::Migration
 def up
    CompanyPrivilege.create!(name: 'can_dispatch_challan', description: 'Can Dispatch challan', privilege_classification: 'Manifests')
  end

  def down
    CompanyPrivilege.where(name: 'can_dispatch_challan').map(&:destroy)
  end
end
