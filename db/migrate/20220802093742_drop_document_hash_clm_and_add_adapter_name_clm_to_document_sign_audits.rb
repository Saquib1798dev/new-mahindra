class DropDocumentHashClmAndAddAdapterNameClmToDocumentSignAudits < ActiveRecord::Migration
  def up
		remove_column :document_sign_audits, :document_hash if column_exists?(:document_sign_audits, :document_hash)
		add_column :document_sign_audits, :adapter_name, :string unless column_exists?(:document_sign_audits, :adapter_name)
  end

  def down
		add_column :document_sign_audits, :document_hash, :text unless column_exists?(:document_sign_audits, :document_hash)
		remove_column :document_sign_audits, :adapter_name if  column_exists?(:document_sign_audits, :adapter_name)
  end
end
