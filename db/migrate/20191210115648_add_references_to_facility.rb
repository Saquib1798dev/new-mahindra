class AddReferencesToFacility < ActiveRecord::Migration
  def up
  	  add_column :facilities,:ref1, :string unless column_exists?(:facilities,:ref1)
  	  add_column :facilities,:ref2, :string unless column_exists?(:facilities,:ref2)
  	  add_column :facilities,:ref3, :string unless column_exists?(:facilities,:ref3)
      add_column :facilities,:is_invoice_facility, :boolean unless column_exists?(:facilities,:is_invoice_facility)
      add_column :facilities,:parent_facility_id, :integer unless column_exists?(:facilities,:parent_facility_id)
  end
  def down
      remove_column :facilities,:ref1 if column_exists?(:facilities,:ref1)
      remove_column :facilities,:ref2 if column_exists?(:facilities,:ref2)
      remove_column :facilities,:ref3 if column_exists?(:facilities,:ref3) 
      remove_column :facilities,:is_invoice_facility if column_exists?(:facilities,:is_invoice_facility)
      remove_column :facilities,:parent_facility_id  if column_exists?(:facilities,:parent_facility_id)
  end
end
