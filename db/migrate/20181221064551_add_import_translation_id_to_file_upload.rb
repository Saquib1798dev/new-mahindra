class AddImportTranslationIdToFileUpload < ActiveRecord::Migration
  def up
  	unless column_exists?(:file_uploads, :import_translation_header_id)
  		add_column :file_uploads, :import_translation_header_id,:integer
  	end
  end

  def down
  	if column_exists?(:file_uploads, :import_translation_header_id)
  		remove_column :file_uploads, :import_translation_header_id
  	end
  end
end
