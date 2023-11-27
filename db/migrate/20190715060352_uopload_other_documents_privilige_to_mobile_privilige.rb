class UoploadOtherDocumentsPriviligeToMobilePrivilige < ActiveRecord::Migration
  def up
    CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification("other_documents_upload_for_mobile2",
				"Can Attach other Documents (M)", "Mobile - Browser")
  end

  def down
    cp = CompanyPrivilege.find_by_name_and_description_and_privilege_classification("other_documents_upload_for_mobile2",
				"Can Attach other Documents (M)", "Mobile - Browser")
    cp.destroy if cp.present?
  end
end
