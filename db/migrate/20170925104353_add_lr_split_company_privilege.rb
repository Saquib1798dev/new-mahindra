class AddLrSplitCompanyPrivilege < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: "split_consignment", description: "Can split consignment", privilege_classification: 'Consignments') unless CompanyPrivilege.find_by_name("split_consignment").present?
  end

  def down
  	CompanyPrivilege.where(name: "split_consignment").map(&:destroy)
  end
end