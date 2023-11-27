class CreateImportTranslationDetails < ActiveRecord::Migration
  def up
  	create_table :import_translation_details do |t|
  		t.integer :import_translation_header_id
  		t.string :field
  		t.string :field_type
  		t.string :field_value
  		t.timestamps
  	end
  end

  def down
  	if table_exists?(:import_translation_details)
  		drop_table :import_translation_details
  	end
  end
end
