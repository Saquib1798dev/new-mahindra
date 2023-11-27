class AddOutsourcedManualComapnyPermission < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "book_turbo_outsourced_manual_consignment", description: "Can book turbo manual outsourced consignment") unless CompanyPrivilege.where(name: "book_turbo_outsourced_manual_consignment").exists?
  end

  def down
    CompanyPrivilege.where(name: "book_turbo_outsourced_manual_consignment").map(&:destroy)
  end
end
