class AddNewPrivilegeToViewCostRevenue < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'can_view_cost_revenue_contributors', description: 'Can View Cost/Revenue Contributors', privilege_classification: "Consignments")
    CompanyPrivilege.create(name: 'can_view_cost_revenue_contributors', description: 'Can View Cost/Revenue Contributors', privilege_classification: "Consignments") unless cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name: 'can_view_cost_revenue_contributors', description: 'Can View Cost/Revenue Contributors', privilege_classification: "Freight Billing").last
    cp&.destroy
  end
end
