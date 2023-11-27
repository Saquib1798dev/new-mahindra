class AddFieldIsSealRequiredToCoordinatePairs < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :is_seal_not_required, :boolean, default: false
  end

  def down
  	remove_column :coordinate_pairs, :is_seal_not_required
  end
end
