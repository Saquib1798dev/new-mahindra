class AddIsTtColumnToCompanies < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_tt, :boolean
  end

  def self.down
    remove_column :companies, :is_tt
  end
end
