class AddTypeToCustomTemplate < ActiveRecord::Migration
  def up
    add_column :custom_templates, :template_name, :string, limit: 256
    CustomTemplate.update_all('template_name = template_type')
    CustomTemplate.update_all("template_type = 'export'")
  end

  def down
    CustomTemplate.update_all('template_type = template_name')
    remove_column :custom_templates, :template_name
  end
end
