class AddColumnLastSignInAtInUsers < ActiveRecord::Migration
  def up
  	add_column :users, :last_sign_in_at, :datetime
  end

  def down
  	remove_column :users, :last_sign_in_at
  end
end
