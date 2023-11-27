class AddSystemGeneratedCodeInCompanyAndFacility < ActiveRecord::Migration
 def self.up
    add_column :companies, :system_generated_code, :boolean, :default => false
    add_column :facilities, :system_generated_code, :boolean, :default => false
  end

  def self.down
    remove_column :companies, :system_generated_code
    remove_column :facilities, :system_generated_code
  end
end
