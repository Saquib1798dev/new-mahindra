class AddGeneratedPasswordToUser < ActiveRecord::Migration
  def self.up
    add_column :users, :generated_crypted_password, :string, limit: 40  unless column_exists?(:users, :generated_crypted_password)
    add_column :users, :generated_password_date, :datetime unless column_exists?(:users, :generated_password_date)
    add_column :users, :password_history, :string, limit: 1000 unless column_exists?(:users, :password_history)
  end

  def self.down
    remove_column :users, :generated_crypted_password if column_exists?(:users, :generated_crypted_password)
    remove_column :users, :generated_password_date if column_exists?(:users, :generated_password_date)
    remove_column :users, :password_history if column_exists?(:users, :password_history)
  end
end
