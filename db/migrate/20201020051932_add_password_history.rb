class AddPasswordHistory < ActiveRecord::Migration
  def up
    remove_column :users, :password_history if column_exists?(:users, :password_history)
    unless table_exists?(:password_histories)
      create_table :password_histories do |t|
        t.references  :user
        t.string      :crypted_password, limit: 40
        t.string      :salt, limit: 40
        t.timestamps
        t.userstamps
      end
    end
    add_index :password_histories, :user_id unless index_exists?(:password_histories, :user_id)

  end

  def down
    drop_table :password_histories if table_exists?(:password_histories)
  end

end
