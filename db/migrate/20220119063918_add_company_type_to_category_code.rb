class AddCompanyTypeToCategoryCode < ActiveRecord::Migration
  def up 
    cct = CategoryCodeType.where(category: "CompanyType", managed_by_shipx_customer: true)
    cct = CategoryCodeType.create(category: "CompanyType", managed_by_shipx_customer: true) unless cct.present?
  end

  def down
    CategoryCode.where(category: "CompanyType").map(&:destroy)
    CategoryCodeType.where(category: "CompanyType").map(&:destroy)
  end
end
