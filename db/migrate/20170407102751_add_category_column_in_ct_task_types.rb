class AddCategoryColumnInCtTaskTypes < ActiveRecord::Migration
  def self.up
	 add_column :ct_task_types, :category, :integer
	 ["Tracking", "Approval", "Execution", "Revision"].each do |value|
	 	CategoryCode.create(name:value,category:"Task")
	 end
   Ct::TaskType.update_all(category:CategoryCode.find_by_name_and_category("Tracking","Task").id)
  end

  def self.down
  	remove_column :ct_task_types, :category
  	CategoryCode.delete_all(category:"Task")
  end
end
