class CreateCustomPrints < ActiveRecord::Migration
  def self.up
    create_table :custom_prints do |t|
      t.integer  :company_id
      t.string   :print_type,         :limit => 50 
      t.string   :custom_file_name,   :limit => 255
      t.timestamps
    end
  end

  def self.down
    drop_table :custom_prints
  end
end
