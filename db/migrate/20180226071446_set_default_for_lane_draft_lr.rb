class SetDefaultForLaneDraftLr < ActiveRecord::Migration
  def self.up
  	remove_column :coordinate_pairs, :consider_draft_lr
    add_column :coordinate_pairs, :consider_draft_lr, :string, :default => "N"
  end

  def self.down
  	remove_column :coordinate_pairs, :consider_draft_lr
  end
end
