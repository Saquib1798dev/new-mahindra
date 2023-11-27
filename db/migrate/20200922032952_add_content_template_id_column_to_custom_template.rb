class AddContentTemplateIdColumnToCustomTemplate < ActiveRecord::Migration
  def up
  	add_column :custom_templates, :content_template_id, :string unless column_exists?(:custom_templates, :content_template_id)
  end

  def down
  	remove_column :custom_templates, :content_template_id if column_exists?(:custom_templates, :content_template_id)
  end
end
