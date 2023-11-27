class AddReviewRequiredFlagToRatingRule < ActiveRecord::Migration
  def self.up
    add_column :rating_rules, :is_review_required, :boolean
  end

  def self.down
    remove_column :rating_rules, :is_review_required
  end
end
