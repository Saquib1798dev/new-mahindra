class FixForIntegrationPrivilegeClassification < ActiveRecord::Migration
  def up
    CompanyPrivilege.where(privilege_classification: "integration").update_all(privilege_classification: "Integration")
  end

  def down
    #Not required
  end
end
