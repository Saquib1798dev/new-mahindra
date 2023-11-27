class AddPrivilegeClassificationToCompanyPrivilege < ActiveRecord::Migration
  def change
    add_column :company_privileges, :privilege_classification, :string
  end
end
