class AddPackageLabelPrivilegeToclassifiedPrivileges < ActiveRecord::Migration
  def self.up
    CompanyPrivilege.create(:description => 'Lr Package Label (M)', :name => 'manage_package_labels', privilege_classification: "Mobile - Browser")
  end

  def self.down
    CompanyPrivilege.where(:description => 'Lr Package Label (M)', :name => 'manage_package_labels', privilege_classification: "Mobile - Browser").map(&:destroy)
  end
end
