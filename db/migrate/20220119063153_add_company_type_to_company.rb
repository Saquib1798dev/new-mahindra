class AddCompanyTypeToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :company_type, :string unless column_exists?(:companies, :company_type)
  end

  def down
    remove_column :companies, :company_type if column_exists?(:companies, :company_type)
  end
end
