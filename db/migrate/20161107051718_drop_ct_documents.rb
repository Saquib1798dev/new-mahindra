class DropCtDocuments < ActiveRecord::Migration
  def change
    drop_table :ct_documents do |t|
      t.integer  "operator_id"
      t.datetime "created_at"
      t.datetime "updated_at"
      t.string   "sheet_file_name"
      t.string   "sheet_content_type"
      t.integer  "sheet_file_size"
      t.datetime "sheet_updated_at"
    end
  end
end
