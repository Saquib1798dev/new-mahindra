class AddCustomReports < ActiveRecord::Migration
  def up
  	create_table :custom_reports do |t|
  		t.string 	  :name
  		t.integer 	:privilege_id
      t.string    :report_url
  		t.userstamps
      t.timestamps
  	end
    CategoryCode.create!(name: 'Custom Reports', category: 'PrivilegeClassification') if CategoryCode.where(name: 'Custom Reports', category: 'PrivilegeClassification').blank?
  end

  def down
    drop_table :custom_reports
  end
end
