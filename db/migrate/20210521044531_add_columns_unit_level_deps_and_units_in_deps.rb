class AddColumnsUnitLevelDepsAndUnitsInDeps < ActiveRecord::Migration
  def up
  	add_column(:deps_incidents, :units, :integer) unless column_exists?(:deps_incidents, :units)
  	add_column(:deps_incidents, :unit_level_deps, :boolean) unless column_exists?(:deps_incidents, :unit_level_deps) 
  end

  def down
  	remove_column(:deps_incidents, :units) if column_exists?(:deps_incidents, :units)
  	remove_column(:deps_incidents, :unit_level_deps) if column_exists?(:deps_incidents, :unit_level_deps)
  end
end
