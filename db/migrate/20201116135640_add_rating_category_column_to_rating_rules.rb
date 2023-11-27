class AddRatingCategoryColumnToRatingRules < ActiveRecord::Migration
  def up
  	add_column :rating_rules, :rating_category, :string unless column_exists?(:rating_rules, :rating_category)
  end

  def down
  	remove_column :rating_rules, :rating_category if column_exists?(:rating_rules, :rating_category)
  end
end
