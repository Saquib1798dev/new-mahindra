class AddRatingCategoryToCategoryTypes < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(category: "RatingCategory",managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("RatingCategory").blank?
  end

  def down
  	CategoryCodeType.find_by_category(category: "RatingCategory").destroy if CategoryCodeType.find_by_category("RatingCategory").present?
  end
end
