class AddCurrentUserTokenToUser < ActiveRecord::Migration
  def change
    add_column   :users,  :current_user_token, :string
  end
end
