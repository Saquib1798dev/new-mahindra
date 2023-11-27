class AddColumnAutoBookRequiredToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :auto_book_required, :string unless column_exists?(:companies, :auto_book_required)
 end

 def down
  	remove_column :companies, :auto_book_required if column_exists?(:companies, :auto_book_required)
 end
end
