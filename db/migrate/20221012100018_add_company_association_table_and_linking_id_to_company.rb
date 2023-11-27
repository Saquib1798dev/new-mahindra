class AddCompanyAssociationTableAndLinkingIdToCompany < ActiveRecord::Migration
  def self.up
    create_table :company_associations do |t|
      t.column :name, :string
      t.timestamps
      t.userstamps
    end unless table_exists?(:company_associations)
    add_column :companies, :company_association_id, :integer unless column_exists?(:companies, :company_association_id)
    add_column :users, :primary_user_id, :integer unless column_exists?(:users, :primary_user_id)
  end

  def self.down
    drop_table :company_associations if table_exists?(:company_associations)
    remove_column :companies, :company_association_id if column_exists?(:companies, :company_association_id)
    remove_column :users, :primary_user_id if column_exists?(:users, :primary_user_id)
  end
end
