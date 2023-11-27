class AddCompanyPriviliegeForFreightContractReport < ActiveRecord::Migration
	def up
  	CompanyPrivilege.create(name: "freight_contract_report", description: "Can execute Freight Contract report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('freight_contract_report').try(:destroy)
  end
end
