class AddSsoConfigsTable < ActiveRecord::Migration

  def up
    unless table_exists?(:sso_configs)
      create_table :sso_configs do |t|
        t.string :name, limit: 50
        t.string :uid, limit: 20
        t.string :idp_metadata_url, limit: 100
        t.text :config_json
        t.string :custom_logout_url, limit: 100
        t.userstamps
        t.timestamps
      end
      add_index :sso_configs, :uid
    end

    add_column :companies, :sso_config_id, :integer unless column_exists?(:companies, :sso_config_id)
  end

  def down
    drop_table :sso_configs if table_exists?(:sso_configs)
    remove_column :companies, :sso_config_id if column_exists?(:companies, :sso_config_id)
  end

end
