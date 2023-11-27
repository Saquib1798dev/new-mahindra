class AddNewColumnIsCompletedToPayment < ActiveRecord::Migration
  def up
    unless column_exists?(:payments, :is_completed)
      add_column :payments, :is_completed, :boolean
    end
  end

  def down
    if column_exists?(:payments, :is_completed)
      remove_column :payments, :is_completed
    end
  end
end
