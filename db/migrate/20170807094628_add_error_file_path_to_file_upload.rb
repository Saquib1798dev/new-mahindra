class AddErrorFilePathToFileUpload < ActiveRecord::Migration
  def up
  	add_column :file_uploads, :error_file_path, :string
  end

  def down
  	remove_column :file_uploads, :error_file_path
  end
end
