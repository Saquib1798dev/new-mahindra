class AddPriviligePrintPackageFromMobile2 < ActiveRecord::Migration
  def up
  	privilege = CompanyPrivilege.where(name: "print_package_label_from_mobile") 
    CompanyPrivilege.create(name: "print_package_label_from_mobile", description: "Can Print Package Label (M)", privilege_classification: "Mobile - Browser") unless privilege.present?
  end

  def down
    CompanyPrivilege.where(name: "print_package_label_from_mobile", description: "Can Print Package Label (M)", privilege_classification: "Mobile - Browser").delete_all
  end
end
