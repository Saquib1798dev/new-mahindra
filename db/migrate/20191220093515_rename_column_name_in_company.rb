class RenameColumnNameInCompany < ActiveRecord::Migration
  def up
  	rename_column :companies, :ref1, :company_ref1
  	rename_column :companies, :ref2, :company_ref2
  	rename_column :companies, :ref3, :company_ref3
  end

  def down
  end
end
