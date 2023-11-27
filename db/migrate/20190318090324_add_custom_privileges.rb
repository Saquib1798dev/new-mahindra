class AddCustomPrivileges < ActiveRecord::Migration
  def up
    unless table_exists?(:custom_privileges)
      create_table :custom_privileges do |t|
        t.string      :name, null: false, limit: 255
        t.string      :description, null: false, limit: 400
        t.integer     :company_id, null: false
        t.string      :privilege_classification, limit: 255
        t.userstamps
        t.timestamps
      end
      add_index :custom_privileges, [:company_id, :name], unique: true, name: 'idx_custom_privileges_on_company_id_name'
    end
    add_column :subscribed_privileges, :privilege_type, :string, :limit => 50, null:false  unless column_exists?(:subscribed_privileges, :privilege_type)
    change_column :subscribed_privileges, :privilege_id, :integer, null:false 
    SubscribedPrivilege.update_all(privilege_type: :CompanyPrivilege)
  end

  def down
    SubscribedPrivilege.where(privilege_type: :CustomPrivilege).destroy_all
    drop_table    :custom_privileges if table_exists?(:custom_privileges)
    remove_column :subscribed_privileges, :privilege_type if column_exists?(:subscribed_privileges, :privilege_type)
  end

end
