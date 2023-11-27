class AddCanShowDraftLrFlagInLane < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :consider_draft_lr, :string
  end

  def down
  	remove_column :coordinate_pairs, :consider_draft_lr
  end
end
