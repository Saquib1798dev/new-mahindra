class UpdateInvoicePrivilegeDescriptionToCamelCaseInCompanyPrivileges < ActiveRecord::Migration
  def up

    CompanyPrivilege.where(name: "can_edit_consignment_contents", privilege_classification: "Consignments").try(:last).update_attribute(:description, "Can edit consignment contents")
    CompanyPrivilege.where(name: "can_add_new_consignment_contents", privilege_classification: "Consignments").try(:last).update_attribute(:description, "Can add new consignment contents")
    CompanyPrivilege.where(name: "can_edit_product_invoice_details", privilege_classification: "Consignments").try(:last).update_attribute(:description, "Can edit product invoice details")

  end

  def down
    CompanyPrivilege.where(name: "can_edit_consignment_contents", privilege_classification: "Consignments").try(:last).update_attribute(:description, "can edit consignment contents")
    CompanyPrivilege.where(name: "can_add_new_consignment_contents", privilege_classification: "Consignments").try(:last).update_attribute(:description, "can add new consignment contents")
    CompanyPrivilege.where(name: "can_edit_product_invoice_details", privilege_classification: "Consignments").try(:last).update_attribute(:description, "can edit product invoice details")
  end
end
