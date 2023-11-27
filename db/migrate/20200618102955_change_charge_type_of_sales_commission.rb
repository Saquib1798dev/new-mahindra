class ChangeChargeTypeOfSalesCommission < ActiveRecord::Migration
  def up
  	#category_code = CategoryCode.where(category: 'ChargeType', name: 'sales_commision').first
  	#category_code.update_attributes(name: 'sales_commission',description: "Sales Commission") if category_code.present? 
    company_privilege = CompanyPrivilege.find_by_name("import_create_Consignment") 
    company_privilege.update_attribute(:description,"Can upload Create Consignment") if company_privilege.present?
  end

  def down
  	category_code = CategoryCode.where(category: 'ChargeType', name: 'sales_commission').first
	  category_code.update_attributes(name: 'sales_commision',description: "Sales Commision") if category_code.present? 
    company_privilege = CompanyPrivilege.where(name:"import_create_Consignment",description:"Can upload Create Consignment").first
    company_privilege.update_attribute(:description,"Can upload Create Consignement") if company_privilege.present?
  end
end
