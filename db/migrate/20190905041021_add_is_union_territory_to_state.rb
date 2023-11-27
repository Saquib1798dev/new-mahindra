class AddIsUnionTerritoryToState < ActiveRecord::Migration
  def up
    add_column :states, :is_union_territory, :boolean, default: false unless column_exists?(:states, :is_union_territory)
  end

  def down
    remove_column :states, :is_union_territory if column_exists?(:states, :is_union_territory)
  end

end
