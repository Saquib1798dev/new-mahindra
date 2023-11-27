def get_company_privileges(privileges, create=false)
  privileges.map do |privilege| 
    name = privilege[:name]
    description = privilege[:description]  || privilege[:name].humanize
    cp = CompanyPrivilege.find_by_name(name) 
    cp = CompanyPrivilege.create!(:name => name, :description => description) if cp.blank? && create
    cp
  end.compact
end

def copy_subscriptions(from_privilege_id, new_privilege_id)
  SubscribedCompanyPrivilege.find_all_by_company_privilege_id(from_privilege_id).each do |scp|
    unless SubscribedCompanyPrivilege.find_by_company_id_and_company_privilege_id(scp.company_id, new_privilege_id)
      SubscribedCompanyPrivilege.create!(:company_id => scp.company_id,
                                         :company_privilege_id => new_privilege_id)
    end
  end

  SubscribedPrivilege.find_all_by_privilege_id(from_privilege_id).each do |scp|
    unless SubscribedPrivilege.find_by_privilege_group_id_and_privilege_id(scp.privilege_group_id, new_privilege_id)
      SubscribedPrivilege.create!(:privilege_group_id => scp.privilege_group_id,
                                  :privilege_id =>  new_privilege_id)
    end
  end
end

def destroy_subscriptions(privilege_id)
  SubscribedCompanyPrivilege.find_all_by_company_privilege_id(privilege_id).map(&:destroy)
  SubscribedPrivilege.find_all_by_privilege_id(privilege_id).map(&:destroy)
end
