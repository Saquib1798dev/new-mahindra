class AddWhenToProvisionColumnsToContract < ActiveRecord::Migration
  def up
    add_column "contracts", "when_to_provision", :string, default: 'delivered' unless column_exists?(:contracts, :when_to_provision)
  end

  def down
    remove_column "contracts", "when_to_provision"
  end
end
