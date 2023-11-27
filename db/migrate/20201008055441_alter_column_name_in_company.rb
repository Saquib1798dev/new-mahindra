class AlterColumnNameInCompany < ActiveRecord::Migration
   def up
    rename_column :companies, :auto_book_required, :auto_book_procurement if column_exists?(:companies, :auto_book_required)
   end

   def down
   end
end
