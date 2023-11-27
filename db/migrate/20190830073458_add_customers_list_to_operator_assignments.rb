class AddCustomersListToOperatorAssignments < ActiveRecord::Migration
  def self.up
    add_column :ct_operator_assignments, :customers_list, :string, default: [].to_yaml
  end

  def self.down
    remove_column :ct_operator_assignments, :customers_list
  end
end
