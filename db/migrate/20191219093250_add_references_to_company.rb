class AddReferencesToCompany < ActiveRecord::Migration
  def up
  	  add_column :companies,:ref1, :string unless column_exists?(:companies,:ref1)
  	  add_column :companies,:ref2, :string unless column_exists?(:companies,:ref2)
  	  add_column :companies,:ref3, :string unless column_exists?(:companies,:ref3)
  end
  def down
      remove_column :companies,:ref1 if column_exists?(:companies,:ref1)
      remove_column :companies,:ref2 if column_exists?(:companies,:ref2)
      remove_column :companies,:ref3 if column_exists?(:companies,:ref3) 
  end
end
