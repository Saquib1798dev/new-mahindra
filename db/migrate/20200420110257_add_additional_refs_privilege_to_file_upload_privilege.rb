class AddAdditionalRefsPrivilegeToFileUploadPrivilege < ActiveRecord::Migration
  def up
    create_company_privilege("import_additional_refs", "Can Import Additional Refs")
  end

  def down
    delete_company_privilege("import_additional_refs", "Can Import Additional Refs")
  end

  def create_company_privilege(p_name, p_desc)
  	cp = CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification(p_name, p_desc, "File Uploads")
  end

  def delete_company_privilege(p_name, p_desc)
  	cp = CompanyPrivilege.find_by_name_and_description_and_privilege_classification(p_name, p_desc, "File Uploads")
  	cp.destroy if cp.present?
  end
end
