class AddContractToCategoryCodeType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.where(category: CategoryCode::CONTRACT)
    if !cct.present?
      cct = CategoryCodeType.create(category: CategoryCode::CONTRACT, managed_by_shipx_customer: true)
    end
  end

  def down
    CategoryCodeType.where(category: CategoryCode::CONTRACT).map(&:destroy) 
  end
end
