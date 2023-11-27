class AddInheritContractId < ActiveRecord::Migration
  def self.up
  	unless column_exists?(:contracts, :inherited_from_contract_id)
  	  add_column :contracts, :inherited_from_contract_id, :integer
  	end
  end

  def self.down
  	if column_exists?(:contracts, :inherited_from_contract_id)
  	remove_column :contracts, :inherited_from_contract_id
    end
  end
end
