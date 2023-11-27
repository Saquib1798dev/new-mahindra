class AddColumnToFacility < ActiveRecord::Migration
  def self.up
    add_column :facilities, :managed_by_company_id, :integer
  end

  def self.down
    remove_column :facilities, :managed_by_company_id
  end
end
