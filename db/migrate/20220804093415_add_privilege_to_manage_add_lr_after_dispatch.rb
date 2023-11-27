class AddPrivilegeToManageAddLrAfterDispatch < ActiveRecord::Migration
  def up
     CompanyPrivilege.create(name: "can_add_lr_after_dispatch", description: "Can Add Lr After Dispatch", privilege_classification: "Manifests") unless CompanyPrivilege.where(name: "can_add_lr_after_dispatch", description: "Can Add Lr After Dispatch", privilege_classification: "Manifests").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_add_lr_after_dispatch", description: "Can Add Lr After Dispatch", privilege_classification: "Manifests")
    cp.map(&:destroy) if cp.present?
  end
end
