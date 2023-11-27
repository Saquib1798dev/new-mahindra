class AddDocumentFileNameAndDocumentContentTypeAndDocumentFileSizeAndDocumentUpdatedAtAndActionAndStatusAndCreatorIdAndUpdaterIdAndCreatedAtAndErrorFilePathToSupportUtils < ActiveRecord::Migration
  def change
    add_column :support_utils, :document_file_name, :string
    add_column :support_utils, :document_content_type, :string
    add_column :support_utils, :document_file_size, :string
    add_column :support_utils, :document_updated_at, :string
    add_column :support_utils, :action, :string
    add_column :support_utils, :status, :string
    add_column :support_utils, :creator_id, :integer
    add_column :support_utils, :updater_id, :integer
    add_column :support_utils, :error_file_path, :string
  end
end
