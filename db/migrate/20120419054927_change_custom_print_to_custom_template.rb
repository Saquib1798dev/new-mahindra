class ChangeCustomPrintToCustomTemplate < ActiveRecord::Migration
  def self.up
    rename_table   :custom_prints,     :custom_templates
    add_column     :custom_templates,  :template_type, :string, :limit => 50
    CustomTemplate.all.each { |ct| ct.template_type = ct.print_type; ct.save! }
    remove_column  :custom_templates,  :print_type
  end

  def self.down
    add_column     :custom_templates,  :print_type,    :string, :limit => 50
    CustomTemplate.all.each { |ct| ct.print_type = ct.template_type; ct.save! }
    remove_column  :custom_templates,   :template_type
    rename_table   :custom_templates,  :custom_prints 
  end
end
