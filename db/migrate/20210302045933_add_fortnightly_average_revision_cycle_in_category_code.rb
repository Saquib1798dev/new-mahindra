class AddFortnightlyAverageRevisionCycleInCategoryCode < ActiveRecord::Migration
  def up
  	CategoryCode.create!(name: "FORTNIGHTLY", category: "AverageRevisionCyclePeriod") if CategoryCode.find_by_name_and_category("FORTNIGHTLY", "AverageRevisionCyclePeriod").blank?
  end

  def down
  	CategoryCode.find_by_name_and_category("FORTNIGHTLY", "AverageRevisionCyclePeriod").destroy if CategoryCode.find_by_name_and_category("FORTNIGHTLY", "AverageRevisionCyclePeriod").present?
  end
end
