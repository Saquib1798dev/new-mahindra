class AddRefColumnToProvisionDetail < ActiveRecord::Migration
  def up
    add_column :provision_details, :ref7, :string
    add_column :provision_details, :ref8, :string
    add_column :provision_details, :ref9, :string
   
  end

  def down
    remove_column :provision_details, :ref7
    remove_column :provision_details, :ref8
    remove_column :provision_details, :ref9    
  end
end
