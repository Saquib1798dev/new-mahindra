class AddPriviliegeForLrPrint < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "generate_lr_print", description: "Print consignment", privilege_classification: 'Consignments')
  end

  def down
  	CompanyPrivilege.where(name: "generate_lr_print", privilege_classification: 'Consignments').delete_all
  end
end
