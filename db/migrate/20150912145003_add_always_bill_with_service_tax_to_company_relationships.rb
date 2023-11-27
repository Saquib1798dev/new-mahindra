class AddAlwaysBillWithServiceTaxToCompanyRelationships < ActiveRecord::Migration
  def up
    add_column :company_relationships, :always_bill_with_service_tax, :boolean , :default=>false
  end
  def down
    remove_column :company_relationships, :always_bill_with_service_tax
  end
end
