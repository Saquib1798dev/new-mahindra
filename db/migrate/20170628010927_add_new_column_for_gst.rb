class AddNewColumnForGst < ActiveRecord::Migration
  def up
  	add_column :states, :code, :string
  	add_column :services, :code, :string
  	add_column :services, :description, :string
  	add_column :custom_templates, :start_date, :date , :default=>nil
  	add_column :custom_templates, :end_date, :date , :default=>nil
  	CustomTemplate.all.each do |ct|
  		ct.update_attributes!(start_date: Date.new(2000, 1, 1), end_date: Date.new(2050, 1 , 1))
  	end
  end

  def down
  	remove_column :states, :code
  	remove_column :services, :code
  	remove_column :services, :description
  	remove_column :custom_templates, :start_date
  	remove_column :custom_templates, :end_date
  end
end
