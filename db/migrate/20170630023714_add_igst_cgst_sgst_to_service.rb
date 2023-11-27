class AddIgstCgstSgstToService < ActiveRecord::Migration
  def up
  	add_column :services, :cgst_rate1, :float, :default=>0
  	add_column :services, :sgst_rate1, :float, :default=>0
  	add_column :services, :igst_rate1, :float, :default=>0
  	add_column :services, :cgst_rate2, :float, :default=>0
  	add_column :services, :sgst_rate2, :float, :default=>0
  	add_column :services, :igst_rate2, :float, :default=>0
  end

  def down
  	remove_column :services, :cgst_rate1
  	remove_column :services, :sgst_rate1
  	remove_column :services, :igst_rate1
  	remove_column :services, :cgst_rate2
  	remove_column :services, :sgst_rate2
  	remove_column :services, :igst_rate2
  end
end
