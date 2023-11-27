class AddCustomerBookClosureDateToCompany < ActiveRecord::Migration
  def change
    add_column :companies, :customer_book_closure_date, :date
  end
end
