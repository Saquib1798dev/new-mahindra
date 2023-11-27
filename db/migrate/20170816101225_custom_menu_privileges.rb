class CustomMenuPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(:name => "can_view_custom_menu", :description => "Can view Custom Menu") unless CompanyPrivilege.where(name: 'can_view_custom_menu').present?
  end

  def down
    CompanyPrivilege.find_by_name("can_view_custom_menu").try(:destroy)
  end
end
