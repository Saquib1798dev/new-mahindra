class AddNewColumnRevisionTypeToRevisionRequest < ActiveRecord::Migration
  def up
    add_column :revision_request_headers, :revision_type, :string unless column_exists?(:revision_request_headers, :revision_type)
  end

  def down
    remove_column :revision_request_headers, :revision_type if column_exists?(:revision_request_headers, :revision_type)
  end
end
