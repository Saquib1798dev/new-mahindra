class PrivilegeForProductDetailsPrint < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_print_product_details", description: "Can Print Product Details on Print", privilege_classification: "Manifests") unless CompanyPrivilege.where(name: "can_print_product_details").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_print_product_details", description: "Can edit Delivery order number", privilege_classification: "Manifests")
    cp.map(&:destroy) if cp.present?
  end
end
