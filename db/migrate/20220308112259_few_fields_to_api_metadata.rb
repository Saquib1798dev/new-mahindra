class FewFieldsToApiMetadata < ActiveRecord::Migration
  def up
    add_column(:api_metadata, :controller, :string, limit: 100) unless column_exists?(:api_metadata, :controller)
    add_column(:api_metadata, :action, :string, limit: 50) unless column_exists?(:api_metadata, :action)
    add_column(:api_metadata, :format, :string, limit: 20)  unless column_exists?(:api_metadata, :format)
  end

  def down
    remove_column :api_metadata, :controller if column_exists?(:api_metadata, :controller)
    remove_column :api_metadata, :action if column_exists?(:api_metadata, :action)
    remove_column :api_metadata, :format if column_exists?(:api_metadata, :format)
  end
end
