class AddServiceOrderCostContributorsExtension < ActiveRecord::Migration
  def up
   exts_cc = CategoryCode.where(name: "service_order_cost_contributors", category: "Extension Point")
   CategoryCode.create(name: "service_order_cost_contributors", category: "Extension Point", reference_1: "Specific", reference_2: "company, service_provider") unless exts_cc.present?
   end
 
   def down
    CategoryCode.where(name: "service_order_cost_contributors", category: "Extension Point", reference_1: "Specific", reference_2: "company, service_provider").map(&:destroy)
   end

end
