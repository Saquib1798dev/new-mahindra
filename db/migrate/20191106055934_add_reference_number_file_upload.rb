class AddReferenceNumberFileUpload < ActiveRecord::Migration
  def up
  	unless column_exists?(:file_uploads, :reference_id)
  		add_column(:file_uploads, :reference_id,:string)
  	end
  end

  def down
	if column_exists?(:file_uploads, :reference_id)
  		remove_column(:file_uploads, :reference_id)
  	end
  end
end
