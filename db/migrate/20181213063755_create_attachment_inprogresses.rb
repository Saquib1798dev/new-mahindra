class CreateAttachmentInprogresses < ActiveRecord::Migration
  def change
    unless table_exists?(:attachment_inprogresses)
      create_table :attachment_inprogresses do |t|
        t.column :barcode,      :string

        t.userstamps
        t.timestamps
      end
    end
  end
end
