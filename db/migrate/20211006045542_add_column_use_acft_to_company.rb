class AddColumnUseAcftToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :use_acft, :boolean, :default => false unless column_exists?(:companies, :use_acft)
  end
  def down
    remove_column :companies, :use_acft if column_exists?(:companies, :use_acft)
  end
end
