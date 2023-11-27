class AddCompanyPrivililegeForInventoriesInMobileBrowser < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "putaway_store_front_inventory_on_handheld", description: "Can putaway store front inventory on handheld", privilege_classification: "Mobile - Browser")
  end

  def down
  	CompanyPrivilege.where(name: "putaway_store_front_inventory_on_handheld", description: "Can putaway store front inventory on handheld", privilege_classification: "Mobile - Browser").destroy
  end
end
