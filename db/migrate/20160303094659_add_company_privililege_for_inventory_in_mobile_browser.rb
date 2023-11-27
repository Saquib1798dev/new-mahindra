class AddCompanyPrivililegeForInventoryInMobileBrowser < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "move_inventory_on_handheld", description: "Can move inventory on handheld", privilege_classification: "Mobile - Browser")
  	CompanyPrivilege.create(name: "putaway_inventory_on_handheld", description: "Can putaway inventory on handheld", privilege_classification: "Mobile - Browser")
  end

  def down
  end
end
