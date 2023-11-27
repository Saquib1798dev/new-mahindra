class CreateNumericRanges < ActiveRecord::Migration
  def self.up
    create_table :numeric_ranges do |t|
      t.string  :range_type,   :limit => 15
      t.integer :company_id
      t.integer :facility_id
      t.string  :range_prefix, :limit => 15
      t.string  :range_suffix, :limit => 15
      t.integer :range_1_start
      t.integer :range_1_end
      t.integer :range_1_current
      t.integer :range_2_start
      t.integer :range_2_end
      t.integer :range_2_current
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :numeric_ranges
  end
end
