class RenameColumnIsSealRequireInCompanyTable < ActiveRecord::Migration
  def up
  	rename_column :companies, :is_seal_required, :seal_number_not_required
  end

  def down
  	rename_column :companies, :seal_number_not_required, :is_seal_required
  end
end
