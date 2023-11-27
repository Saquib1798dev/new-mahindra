class RenameColumnShowNamesInCompanies < ActiveRecord::Migration
  def self.up
    rename_column :companies, :is_pro, :show_names
  end

  def self.down
    rename_column :companies, :show_names, :is_pro
  end
end
