class AddRefInPayment < ActiveRecord::Migration
  def up
    add_column :payments, :ref1, :string
    add_column :payments, :ref2, :string
    add_column :payments, :ref3, :string
    add_column :payments, :ref1_name, :string
    add_column :payments, :ref2_name, :string
    add_column :payments, :ref3_name, :string
  end

  def down
    remove_column :payments, :ref1
    remove_column :payments, :ref2
    remove_column :payments, :ref3
    remove_column :payments, :ref1_name
    remove_column :payments, :ref2_name
    remove_column :payments, :ref3_name
  end
end
