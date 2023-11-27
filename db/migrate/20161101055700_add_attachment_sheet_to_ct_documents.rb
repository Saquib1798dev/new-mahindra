class AddAttachmentSheetToCtDocuments < ActiveRecord::Migration
  def self.up
    change_table :ct_documents do |t|
      t.attachment :sheet
    end
  end

  def self.down
    remove_attachment :ct_documents, :sheet
  end
end
