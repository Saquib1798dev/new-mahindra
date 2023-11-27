class AddColumnToCustomTemplate < ActiveRecord::Migration
  def up
    add_column :custom_templates, :print_format_name , :string
  end

  def down
    remove_column :custom_templates, :print_format_name
  end
end
