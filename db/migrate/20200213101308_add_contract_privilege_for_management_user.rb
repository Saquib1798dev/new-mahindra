class AddContractPrivilegeForManagementUser < ActiveRecord::Migration
  def change
    view_cust_ct_priv = CompanyPrivilege.find_by_name("view_customer_contract")
    view_vend_ct_priv = CompanyPrivilege.find_by_name("view_vendor_contract")

    def create_company_level_privilege_if_required(_company, cust_priv_id, vend_priv_id)
      cust_ct_priv_company_level = _company.subscribed_company_privileges.find_by_company_privilege_id(cust_priv_id)
      _company.subscribed_company_privileges.create!(company_privilege_id: cust_priv_id) if cust_ct_priv_company_level.nil?

      vend_ct_priv_company_level = _company.subscribed_company_privileges.find_by_company_privilege_id(vend_priv_id)
      _company.subscribed_company_privileges.create!(company_privilege_id: vend_priv_id) if vend_ct_priv_company_level.nil? 
    end

    def create_subscribed_privileges_if_required(pg, cust_priv_id, vend_priv_id)
      cust_ct_priv =  pg.subscribed_privileges.find_by_privilege_id(cust_priv_id)
      pg.subscribed_privileges.create!(privilege_id: cust_priv_id, privilege_type: "CompanyPrivilege") if cust_ct_priv.nil?

      vend_ct_priv =  pg.subscribed_privileges.find_by_privilege_id(vend_priv_id)
      pg.subscribed_privileges.create!(privilege_id: vend_priv_id, privilege_type: "CompanyPrivilege") if vend_ct_priv.nil?
    end

    ShipxCustomer.all.map(&:company).each do |_company|
      mgmt_user_pgs  = _company.users.where(is_management: true).map(&:privilege_group).compact.uniq
      next if mgmt_user_pgs.count == 0

      create_company_level_privilege_if_required(_company, view_cust_ct_priv.id, view_vend_ct_priv.id)

      mgmt_user_pgs.each do |pg|
        create_subscribed_privileges_if_required(pg, view_cust_ct_priv.id, view_vend_ct_priv.id)
        pg.privilege_symbols_clear_cache
      end
    end
  end
end
