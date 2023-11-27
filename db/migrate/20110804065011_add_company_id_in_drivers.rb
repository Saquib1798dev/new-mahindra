class AddCompanyIdInDrivers < ActiveRecord::Migration
  def self.up
    add_column :drivers, :company_id, :integer
  end

  def self.down
    remove_column :drivers, :company_id
  end
end
