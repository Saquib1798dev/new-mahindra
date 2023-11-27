class UpdateLegalEntityTypeNameInCategorycode < ActiveRecord::Migration
 def up
    cct = CategoryCodeType.find_by_category("LegalEntityTypeReasonCode")
    cct.update_attributes!(category: "LegalEntityType") if cct.present?
    
    change_column(:companies, :legal_entity_type, :string)

  end

end
