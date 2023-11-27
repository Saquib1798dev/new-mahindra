class AddPrivilegeForPrintingSingleOrLrPackages < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "print_single_package_labels_from_app",description: "Can Print Single Package Label", privilege_classification: "App Views") unless CompanyPrivilege.find_by_name("print_single_package_labels_from_app").present?
  end

  def down
  	CompanyPrivilege.find_all_by_name(["print_single_package_labels_from_app"] ).map(&:destroy)
  end
end
