class AddMasterPackageLabelPrivilegeToclassifiedPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(:description => 'Lr Master Package Label (M)', :name => 'manage_master_package_labels', privilege_classification: "Mobile - Browser")
  end

  def down
    CompanyPrivilege.where(:description => 'Lr Master Package Label (M)', :name => 'manage_master_package_labels', privilege_classification: "Mobile - Browser").map(&:destroy)
  end
end
