class AddFieldsToApiMetadata < ActiveRecord::Migration
  def up
    change_column(:api_metadata, :format, :string, limit: 100) if  column_exists?(:api_metadata, :format)
    add_column(:api_metadata, :uri, :string, limit: 4000) unless column_exists?(:api_metadata, :uri)
    add_column(:api_metadata, :ref1, :string, limit: 4000) unless column_exists?(:api_metadata, :ref1)
    add_column(:api_metadata, :ref2, :string, limit: 4000) unless column_exists?(:api_metadata, :ref2)
    add_column(:api_metadata, :ref3, :string, limit: 4000) unless column_exists?(:api_metadata, :ref3)

  end

  def down
    remove_column(:api_metadata, :uri) if column_exists?(:api_metadata, :uri)
    remove_column(:api_metadata, :ref1) if column_exists?(:api_metadata, :ref1)
    remove_column(:api_metadata, :ref2) if column_exists?(:api_metadata, :ref2)
    remove_column(:api_metadata, :ref3) if column_exists?(:api_metadata, :ref3)
  end

end
