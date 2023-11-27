class AddPlanAcrossFacilities < ActiveRecord::Migration
   def up
    cp = CompanyPrivilege.where(name: "plan_across_facilities", description:  "Plan Across Facilities", privilege_classification: "Lanes")
    CompanyPrivilege.create(name: "plan_across_facilities", description: "Plan Across Facilities", privilege_classification: "Lanes") unless cp.present? 
  end

  def down
    cp = CompanyPrivilege.where(name: "plan_across_facilities", description: "Plan Across Facilities", privilege_classification: "Lanes")
    cp.map(&:destroy) if cp.present?
  end
end
