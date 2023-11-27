class AddReferenceTypeToCategoryType < ActiveRecord::Migration
  def up
    rt = CategoryCodeType.where(category: 'RequestType').first
    rt.update_attributes(reference_1_type: CategoryCode::TYPE_CATEGORY) if rt.present? 
    dt = CategoryCodeType.where(category: 'DocumentType').first
    dt.update_attributes(reference_1_type: CategoryCode::TYPE_CATEGORY) if dt.present?
  end

  def down
    rt = CategoryCodeType.where(category: 'RequestType').first
    rt.update_attributes(reference_1_type: nil) if rt.present? 
    dt = CategoryCodeType.where(category: 'DocumentType').first
    dt.update_attributes(reference_1_type: nil) if dt.present?
  end
end
