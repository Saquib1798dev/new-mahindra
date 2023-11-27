class UpdateAndCreatePrivilegeForAddtionalRefImport < ActiveRecord::Migration
  def up
  	cpl = CompanyPrivilege.find_by_name "import_additional_refs"
  	cpl.update_attributes(description: "Can Import LR Additional Refs") if cpl.present?
  	generic_cp = CompanyPrivilege.find_by_name("import_additional_refs_generic")
  	CompanyPrivilege.create(name: "import_additional_refs_generic", description: "Can Import Additional Refs", privilege_classification: "File Uploads") unless generic_cp.present?
  end

  def down
  	generic_cp = CompanyPrivilege.find_by_name("import_additional_refs_generic")
  	generic_cp.destroy if generic_cp.present?
  end
end
