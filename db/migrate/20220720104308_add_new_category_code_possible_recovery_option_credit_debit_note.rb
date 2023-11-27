class AddNewCategoryCodePossibleRecoveryOptionCreditDebitNote < ActiveRecord::Migration
  def up
    add_column :invoices, :possible_recovery_option, :integer unless column_exists?(:invoices, :possible_recovery_option)

    CategoryCodeType.create(category: "PossibleRecoveryOption",managed_by_shipx_customer: true)  if CategoryCodeType.find_by_category("PossibleRecoveryOption").blank?
    
    CategoryCode.create(name: "None" ,category: "PossibleRecoveryOption") if CategoryCode.where(name: "None",category: "PossibleRecoveryOption").blank?
    CategoryCode.create(name: "Vendor" ,category: "PossibleRecoveryOption") if CategoryCode.where(name: "Vendor",category: "PossibleRecoveryOption").blank?
    CategoryCode.create(name: "Insurance" ,category: "PossibleRecoveryOption") if CategoryCode.where(name: "Insurance",category: "PossibleRecoveryOption").blank?
    
  end

  def down
    remove_column :invoices, :possible_recovery_option if column_exists?(:invoices, :possible_recovery_option)

    CategoryCodeType.where(category: "PossibleRecoveryOption").last.destroy  if CategoryCodeType.find_by_category("PossibleRecoveryOption").present?
    CategoryCode.where(name: "None" ,category: "PossibleRecoveryOption").last.destroy if CategoryCode.where(name: "None",category: "PossibleRecoveryOption").present?
    CategoryCode.where(name: "Vendor" ,category: "PossibleRecoveryOption").last.destroy if CategoryCode.where(name: "Vendor",category: "PossibleRecoveryOption").present?
    CategoryCode.where(name: "Insurance" ,category: "PossibleRecoveryOption").last.destroy if CategoryCode.where(name: "Insurance",category: "PossibleRecoveryOption").present?
  end
end
