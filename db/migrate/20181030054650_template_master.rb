class TemplateMaster < ActiveRecord::Migration
  def up
    unless table_exists?(:template_masters)
      create_table :template_masters do |t|
        t.string :template_type, limit: 50
        t.string :template_name, limit: 256
        t.string :name, limit: 50
        t.string :description, limit: 256
        t.string :file_name, limit: 256
        t.userstamps
        t.timestamps
      end
      add_index :template_masters, [:template_type, :template_name], :name => 'idx_template_masters_on_temptype_tempname'
    end
    unless column_exists?(:custom_templates, :template_master_id)
      add_column :custom_templates, :template_master_id, :integer
    end
  end

  def down
    if table_exists?(:template_masters)
      drop_table :template_masters
    end
    if column_exists?(:custom_templates, :template_master_id)
      remove_column :custom_templates, :template_master_id
    end
  end
end
