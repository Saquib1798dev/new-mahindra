class CreateExtensions < ActiveRecord::Migration
  def self.up
  	create_table :extensions do |t|
      t.string   :extension_point
      t.string 	 :role
      t.integer  :company_id
      t.string 	 :class_name
      t.string 	 :method_name

      t.userstamps
      t.timestamps
    end
  end

  def self.down
  	drop_table :extensions
  end
end
