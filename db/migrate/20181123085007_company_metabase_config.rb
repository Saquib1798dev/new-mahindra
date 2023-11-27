class CompanyMetabaseConfig < ActiveRecord::Migration
  def up
    unless table_exists?(:company_analytics_configs)
      create_table :company_analytics_configs do |t|
        t.string :analytics_base_url, limit: 100
        t.string :api_key, limit: 100
        t.string :analytics_company_admin_user, limit: 50
        t.string :analytics_company_admin_passwd, limit: 50
        t.text :config_json
        t.integer :company_id
        t.boolean :analytics_enabled
        t.userstamps
        t.timestamps
      end
      add_index :company_analytics_configs, :company_id
    end

  end

  def down
     drop_table :company_analytics_configs if table_exists?(:company_analytics_configs)
  end
end
