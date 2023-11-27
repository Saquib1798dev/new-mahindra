class AddLaneMatchExternalToRatingRule < ActiveRecord::Migration
  def up
    add_column :rating_rules, :is_lane_match_external, :boolean unless column_exists?(:rating_rules, :is_lane_match_external)
  end

  def down
    remove_column :rating_rules, :is_lane_match_external if column_exists?(:rating_rules, :is_lane_match_external)
  end
end
