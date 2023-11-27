class AddAddionalChargeInheritedFromContractIdToContracts < ActiveRecord::Migration
  def up
  	add_column :contracts, :additional_charge_inherited_from_contract_id, :integer unless column_exists?(:contracts, :additional_charge_inherited_from_contract_id)
    
    # For any existing contracts with inheritance, the freight and additional inheritance will map to same
    # For SSO, freight inheritance does not make sense (any more)
    # Since the rates are completely inherited, there should not be any rules associated to inheritee. -- disassociating with contract
    freight_cts = Contract.where('inherited_from_contract_id is not null').pluck(:id)
    Contract.where(id: freight_cts).update_all('additional_charge_inherited_from_contract_id = inherited_from_contract_id')
    Contract.where(id: freight_cts, defined_by: Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE).update_all(inherited_from_contract_id: nil)
    RatingRule.where(contract_id: freight_cts).update_all("contract_id = contract_id + 999000000, updated_at = '#{Time.now.utc}'")
    FreightChargeRevision.where(contract_id: freight_cts).update_all("contract_id = contract_id + 999000000, updated_at = '#{Time.now.utc}'")
  end

  def down
    Contract.where('additional_charge_inherited_from_contract_id is not null').where(inherited_from_contract_id: nil).update_all('inherited_from_contract_id = additional_charge_inherited_from_contract_id')
  	remove_column :contracts, :additional_charge_inherited_from_contract_id if column_exists?(:contracts, :additional_charge_inherited_from_contract_id)
  end
end
