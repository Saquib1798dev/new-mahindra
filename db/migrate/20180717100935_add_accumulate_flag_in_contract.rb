class AddAccumulateFlagInContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :can_accumulate_revision, :boolean
  end

  def down
  	remove_column :contracts, :can_accumulate_revision
  end
end
