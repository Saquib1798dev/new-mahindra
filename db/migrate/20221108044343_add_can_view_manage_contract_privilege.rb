class AddCanViewManageContractPrivilege < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(:name => "view_manage_contract", :description => "Can View Manage Contract", privilege_classification: "Settings")
    CompanyPrivilege.create(:name => "view_manage_contract", :description => "Can View Manage Contract", privilege_classification: "Settings") unless cp.present?
  end

  def down
    CompanyPrivilege.where(:name => "view_manage_contract", :description => "Can View Manage Contract", privilege_classification: "Settings").delete_all
  end
end
