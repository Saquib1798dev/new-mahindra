class AddPasswordValidatorToCompany < ActiveRecord::Migration
  def change
    add_column :companies, :password_scheme, :string, limit: 24
  end
end
