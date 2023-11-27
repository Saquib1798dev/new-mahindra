class AddRoundingLogicToContracts < ActiveRecord::Migration
  def up
    add_column :contracts, :rounding_logic, :string, limit: 1 unless column_exists?(:contracts, :rounding_logic)
  end

  def down
    remove_column :contracts, :rounding_logic if column_exists?(:contracts, :rounding_logic)
  end
end
