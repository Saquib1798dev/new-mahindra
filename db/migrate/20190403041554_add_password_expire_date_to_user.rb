class AddPasswordExpireDateToUser < ActiveRecord::Migration
  def up
    add_column :users, :password_expire_date, :datetime
  end

  def down
  	remove_column :users, :password_expire_date
  end
end
