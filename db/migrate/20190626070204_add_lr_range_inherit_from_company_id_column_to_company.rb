class AddLrRangeInheritFromCompanyIdColumnToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :lr_range_inherit_from_company_id, :integer
  end

  def self.down
    remove_column :companies, :lr_range_inherit_from_company_id
  end
end
