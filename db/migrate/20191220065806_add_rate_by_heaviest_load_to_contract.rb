class AddRateByHeaviestLoadToContract < ActiveRecord::Migration
  def up
    add_column :contracts,:rate_by_heaviest_load, :boolean unless column_exists?(:contracts,:rate_by_heaviest_load)
  end

  def down
    remove_column :contracts,:rate_by_heaviest_load if column_exists?(:contracts,:rate_by_heaviest_load)
  end
end
