class AddStatusAndSuspendedDateToContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :status, :string, default: 'created' unless column_exists?(:contracts, :status)
  	add_column :contracts, :suspended_at, :date unless column_exists?(:contracts, :suspended_at)
  end

  def down
  	remove_column :contracts, :status if column_exists?(:contracts, :status)
  	remove_column :contracts, :suspended_at if column_exists?(:contracts, :suspended_at)
  end
end
