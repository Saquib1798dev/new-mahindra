class RenameColumInFacility < ActiveRecord::Migration
 def up
  	rename_column :facilities, :ref1, :facility_ref1 if column_exists?(:facilities,:ref1)
  	rename_column :facilities, :ref2, :facility_ref2 if column_exists?(:facilities,:ref2)
  	rename_column :facilities, :ref3, :facility_ref3 if column_exists?(:facilities,:ref3)
  end

  def down
  end
end
