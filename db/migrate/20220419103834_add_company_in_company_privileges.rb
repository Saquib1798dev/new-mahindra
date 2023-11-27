class AddCompanyInCompanyPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'create_company', :description => 'Can Create New Company', :privilege_classification => "Pick up Request") unless CompanyPrivilege.where(:name => 'create_company', :privilege_classification => "Pick up Request").present? 
  end

  def down
    CompanyPrivilege.where(name: "create_company", privilege_classification: "Pick up Request").delete_all
  end
end
