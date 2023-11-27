class AddPrivilliageForServiceProviderChallan < ActiveRecord::Migration
  def up
	CompanyPrivilege.create(:name => "view_service_provider_challan", :description => "View service provider challan", privilege_classification: "Consignments")
  end

  def down
  	CompanyPrivilege.find_by_name("view_service_provider_challan").try(:destroy)
  end
end
