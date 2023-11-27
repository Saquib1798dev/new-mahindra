class PrivilegeSearchAcrossCompanies < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(:name => "can_search_across_companies", :description => "Can Search Across Companies", privilege_classification: "Freight Billing") unless CompanyPrivilege.find_by_name('can_search_across_companies').present?
  end

  def down
    CompanyPrivilege.find_by_name("can_search_across_companies").try(:destroy) if CompanyPrivilege.find_by_name('can_search_across_companies').present?
  end
end
