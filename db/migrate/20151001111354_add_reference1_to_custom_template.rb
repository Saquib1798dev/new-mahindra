class AddReference1ToCustomTemplate < ActiveRecord::Migration
  def change
    add_column  :custom_templates, :reference_1, :string
  end
end
