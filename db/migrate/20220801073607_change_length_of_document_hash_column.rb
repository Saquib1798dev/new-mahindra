class ChangeLengthOfDocumentHashColumn < ActiveRecord::Migration
  def change
  	change_column :document_sign_audits, :document_hash, :longtext
  end

end
