class AddDisableReasonToUser < ActiveRecord::Migration
    def self.up
    add_column :users, :disable_reason, :string, limit: 100 unless column_exists?(:users, :disable_reason)
  end

  def self.down
    remove_column :users, :disable_reason if column_exists?(:users, :disable_reason)
  end
end
