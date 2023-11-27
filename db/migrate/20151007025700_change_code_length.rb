class ChangeCodeLength < ActiveRecord::Migration
  def up
    change_column :companies,  :code, :string, limit: 64
    change_column :facilities, :code, :string, limit: 64
  end

  def down
    change_column :companies,  :code, :string, limit: 16
    change_column :facilities, :code, :string, limit: 16
  end
end
