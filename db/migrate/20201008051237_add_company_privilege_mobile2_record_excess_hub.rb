class AddCompanyPrivilegeMobile2RecordExcessHub < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "record_excess_deps", description: "Can Record Excess DEPS (M)", privilege_classification: "Mobile - Browser") unless CompanyPrivilege.find_by_name("record_excess_deps").present?
  end

  def down
    CompanyPrivilege.find_by_name("record_excess_deps").try(:destroy)
  end
end
