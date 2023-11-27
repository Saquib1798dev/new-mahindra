class AddCompanyPrivilegeToViewServiceProviderChallan < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'view_service_provider_challan', description: 'View service provider challan', privilege_classification: 'Consignments') unless CompanyPrivilege.find_by_name('view_service_provider_challan').present?
  end

  def down
    CompanyPrivilege.where(name: 'view_service_provider_challan').map(&:destroy)
  end
end
