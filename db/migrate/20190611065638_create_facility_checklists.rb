class CreateFacilityChecklists < ActiveRecord::Migration

  def self.up
    create_table :facility_checklists do |t|
      t.integer  :check_list_header_id
      t.integer :facility_id
      t.string  :cl_type
      t.timestamps
    end
  end

  def self.down
    drop_table :facility_checklists
  end
end
