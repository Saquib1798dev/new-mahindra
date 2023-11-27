class AddAccountingCategoryToCompanies < ActiveRecord::Migration
  def change
    add_column :companies, :accounting_category, :string
  end
end
