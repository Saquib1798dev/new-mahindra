class AddColumnsLegalEntityNameAndTypeToCompanies < ActiveRecord::Migration
  def up
    add_column :companies, :legal_entity_name, :string unless column_exists?(:companies, :legal_entity_name)
    add_column :facilities, :tan_no, :string unless column_exists?(:facilities, :tan_no)
    
    CategoryCodeType.create(category: "LegalEntityTypeReasonCode",managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("LegalEntityTypeReasonCode").blank?  
    add_column :companies, :legal_entity_type, :integer unless column_exists?(:companies, :legal_entity_type)

  end

  def down
    remove_column :companies, :legal_entity_name if column_exists?(:companies, :legal_entity_name)
    remove_column :facilities, :tan_no if column_exists?(:facilities, :tan_no)
    
    CategoryCodeType.find_by_category("LegalEntityTypeReasonCode").destroy if CategoryCodeType.find_by_category("LegalEntityTypeReasonCode").present?
    remove_column :companies, :legal_entity_type if column_exists?(:companies, :legal_entity_type)
  end
end

