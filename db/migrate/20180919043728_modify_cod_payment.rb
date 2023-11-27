class ModifyCodPayment < ActiveRecord::Migration
  def up
  	if ActiveRecord::Base.connection.table_exists? 'cod_payment'
  		add_column 		:cod_payment, :notes, :string
  		remove_column :cod_payment, :sequence_number
  		remove_column :cod_payment, :payment_date
  		rename_table 	:cod_payment, :cod_payments
  	end
  end
end
