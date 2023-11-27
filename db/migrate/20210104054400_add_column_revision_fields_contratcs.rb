class AddColumnRevisionFieldsContratcs < ActiveRecord::Migration
  def up
  	add_column :contracts, :average_revision_cycle_period, :string unless column_exists?(:contracts,:average_revision_cycle_period)
  	add_column :contracts, :next_revision_date, :date unless column_exists?(:contracts,:next_revision_date)

  	CategoryCodeType.create(category: "AverageRevisionCyclePeriod",managed_by_shipx_customer: false) if CategoryCodeType.find_by_category("AverageRevisionCyclePeriod").blank?
    
    ['DAILY', 'WEEKLY', 'MONTHLY', 'QUARTERLY'].each do |c|
      CategoryCode.create!(name: c, category: "AverageRevisionCyclePeriod")
    end

  end

  def down
  	remove_column :contracts, :average_revision_cycle_period if column_exists?(:contracts,:average_revision_cycle_period)
  	remove_column :contracts, :next_revision_date if column_exists?(:contracts,:next_revision_date)
  
    CategoryCodeType.find_by_category("AverageRevisionCyclePeriod").destroy if CategoryCodeType.find_by_category("AverageRevisionCyclePeriod").present?
  end
end
