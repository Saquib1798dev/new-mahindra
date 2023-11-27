class PrivilegeForAppViews < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "print_lr_package_labels_from_app",description: "Can Print Lr Package Labels", privilege_classification: "App Views") unless CompanyPrivilege.find_by_name("print_lr_package_labels_from_app").present?
  	CompanyPrivilege.create(name: "assign_package_labels_from_app",description: "Can Assign Package Labels", privilege_classification: "App Views") unless CompanyPrivilege.find_by_name("assign_package_labels_from_app").present?
  end

  def down
  	CompanyPrivilege.find_all_by_name(["print_lr_package_labels_from_app", "assign_package_labels_from_app"] ).map(&:destroy)
  end
end
