class AddNewColumnTdsPercentageToPayment < ActiveRecord::Migration
  def up
    unless column_exists?(:payments, :tds_percentage_cc_id)
      add_column :payments, :tds_percentage_cc_id, :integer
    end
  end

  def down
    if column_exists?(:payments, :tds_percentage_cc_id)
      remove_column :payments, :tds_percentage_cc_id
    end
  end
end
