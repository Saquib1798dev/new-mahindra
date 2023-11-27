class AddFacilityCategoryIdInRatingRule < ActiveRecord::Migration
  def self.up
    add_column :rating_rules, :facility_category_id, :integer
  end

  def self.down
    remove_column :rating_rules, :facility_category_id
  end
end
