class AddIsProTmpFlagInCompaniesTable < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_pro, :boolean, :default => false
  end

  def self.down
    remove_column :companies, :is_pro
  end
end
