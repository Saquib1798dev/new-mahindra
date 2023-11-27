class AddCompanyGroupIdToComapnies < ActiveRecord::Migration
  def change
    add_column :companies, :company_group_id, :integer
  end
end
