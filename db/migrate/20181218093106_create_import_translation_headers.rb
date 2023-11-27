class CreateImportTranslationHeaders < ActiveRecord::Migration
  def up
  	create_table :import_translation_headers do |t|
  		t.integer :company_id
  		t.string :import_type
  		t.string :template_name
  		t.timestamps
  	end
  end

  def down
  	if table_exists?(:import_translation_headers)
  		drop_table :import_translation_headers
  	end
  end
end
