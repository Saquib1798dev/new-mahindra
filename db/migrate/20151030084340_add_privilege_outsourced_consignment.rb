class AddPrivilegeOutsourcedConsignment < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "book_turbo_outsourced_consignment", description: "Can book turbo outsourced consignment")
  end

  def down
  end
end
