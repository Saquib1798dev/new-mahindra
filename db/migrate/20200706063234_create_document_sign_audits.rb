class CreateDocumentSignAudits < ActiveRecord::Migration
  def change
    create_table :document_sign_audits do |t|
      t.integer :attachment_id
      t.string :certificate_used
      t.date :date_signed
      t.text :document_hash
      t.userstamps
      t.timestamps
    end
  end
end
