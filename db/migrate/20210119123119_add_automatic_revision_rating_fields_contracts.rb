class AddAutomaticRevisionRatingFieldsContracts < ActiveRecord::Migration
  def up
  	add_column :contracts, :automatic_charge_revision_required, :boolean, :default => false unless column_exists?(:contracts,:automatic_charge_revision_required)
  	add_column :contracts, :revision_charge_type, :string unless column_exists?(:contracts,:revision_charge_type) 
  	
  	add_column :contracts, :increment_slab_type, :string unless column_exists?(:contracts,:increment_slab_type) 
  	add_column :contracts, :base_dpi_increment, :float unless column_exists?(:contracts,:base_dpi_increment) 
  	add_column :contracts, :base_dpi_decrement, :float unless column_exists?(:contracts,:base_dpi_decrement) 
  	add_column :contracts, :increment_slab_value, :float unless column_exists?(:contracts,:increment_slab_value) 
  	add_column :contracts, :increment_slab_roundoff_type, :string unless column_exists?(:contracts,:increment_slab_roundoff_type) 
  	add_column :contracts, :rate_per_slab, :float unless column_exists?(:contracts,:rate_per_slab) 
  	add_column :contracts, :rate_change_type, :string unless column_exists?(:contracts,:rate_change_type) 

  end

  def down
  	remove_column :contracts, :automatic_charge_revision_required if column_exists?(:contracts,:automatic_charge_revision_required)
  	remove_column :contracts, :revision_charge_type if column_exists?(:contracts,:revision_charge_type)
  	remove_column :contracts, :increment_slab_type if column_exists?(:contracts,:increment_slab_type)
  	remove_column :contracts, :base_dpi_increment if column_exists?(:contracts,:base_dpi_increment)
  	remove_column :contracts, :base_dpi_decrement if column_exists?(:contracts,:base_dpi_decrement)
  	remove_column :contracts, :increment_slab_value if column_exists?(:contracts,:increment_slab_value)
  	remove_column :contracts, :increment_slab_roundoff_type if column_exists?(:contracts,:increment_slab_roundoff_type)
  	remove_column :contracts, :rate_per_slab if column_exists?(:contracts,:rate_per_slab)
  	remove_column :contracts, :rate_change_type if column_exists?(:contracts,:rate_change_type)

  end
end
