class CreateSubscribedCompanyPrivileges < ActiveRecord::Migration
  def self.up
    create_table  :subscribed_company_privileges do |t|
      t.integer   :company_id
      t.integer   :company_privilege_id
      t.timestamps
    end
    add_index     :subscribed_company_privileges, [:company_id]
  end

  def self.down
    remove_index  :subscribed_company_privileges, [:company_id]
    drop_table    :subscribed_company_privileges
  end
end
