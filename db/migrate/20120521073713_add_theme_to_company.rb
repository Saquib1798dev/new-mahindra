class AddThemeToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :theme, :string, :limit => 32
  end

  def self.down
    remove_column :companies, :theme
  end
end
