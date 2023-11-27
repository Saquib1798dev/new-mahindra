class AddPrivilegeForCustomerBooksClosure < ActiveRecord::Migration
   def up
    CompanyPrivilege.create(:name => "can_close_customer_books", :description => "Can Close Customer Books", privilege_classification: "Freight Billing")
  end

  def down
    CompanyPrivilege.find_by_name("can_close_customer_books").try(:destroy)
  end
end
