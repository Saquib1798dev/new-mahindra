class AddLastLoginAttemptAndUnsuccessfulLoginAttemptsToUsers < ActiveRecord::Migration
  def change
    add_column :users, :last_login_attempt, :datetime
    add_column :users, :unsuccessful_login_attempts, :integer, :default => 0
  end
end
