class AddPrivillageAddPrimaryCustomerAndProductItem < ActiveRecord::Migration
  def up    
  	CompanyPrivilege.create(:name => "create_primary_customer", :description => "Can create primary customer", privilege_classification: "Pick up Request")
  	CompanyPrivilege.create(:name => "create_product_item", :description => "Can create product item", privilege_classification: "Pick up Request")
  end

  def down
    CompanyPrivilege.find_by_name("create_primary_customer").try(:destroy)
    CompanyPrivilege.find_by_name("create_product_item").try(:destroy)
  end
end
