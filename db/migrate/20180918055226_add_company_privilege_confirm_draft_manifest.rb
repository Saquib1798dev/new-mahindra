class AddCompanyPrivilegeConfirmDraftManifest < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "bulk_confirm_draft_on_manifest", description: "Can execute bulk confirm draft on manifest", privilege_classification: "Manifests")
  end

  def down
  	CompanyPrivilege.find_by_name(name: "bulk_confirm_draft__on_manifest").try(:destroy)
  end
end
